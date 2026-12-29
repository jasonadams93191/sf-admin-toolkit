---
name: sf-guardrails
description: Safety rules to read before acting on any Salesforce org - org classification, production gates, record-data safety, the silent-failure catalog and read-before-write habits. Use before any deploy, retrieve-and-redeploy, data load, anonymous Apex or permission change, and whenever someone says "is this org safe", "which org is this", "can I run this in prod".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce guardrails

Read this before touching an org. Every other skill in this toolkit assumes these rules hold. When a rule here and a technique skill disagree about *whether* something is safe, this skill wins; technique skills only say *how*.

## 1. Classify the org before any org action

Never guess an org's type from its alias, username or a note in a brief. Classify it live, every session, before the first retrieve, deploy, query that exports data, or write.

**Primary source:** `sf org list --json` (or the Salesforce DX MCP server's `list_all_orgs` tool). It returns `isSandbox`, `isScratch` and groups orgs into `sandboxes`, `scratchOrgs` and `nonScratchOrgs`.

```bash
sf org list --json
```

**Do not classify from `sf org display`.** It does not reliably return `isSandbox` / `isScratch`; a check such as `isSandbox === false` against its output evaluates falsy and passes a production org as safe. Use `org display` (or `get_username`) only for connection detail.

**Corroborate from the org itself:**

```sql
SELECT Id, Name, IsSandbox, OrganizationType, InstanceName, TrialExpirationDate FROM Organization
```

| Evidence | Reads as |
|---|---|
| `IsSandbox = true`, instance URL contains `.sandbox.` | Sandbox (type still unknown, see below) |
| `isScratch = true`, or `TrialExpirationDate` set on a scratch org | Scratch org |
| `OrganizationType = 'Developer Edition'`, `IsSandbox = false` | Developer Edition (treat as production if anyone relies on it) |
| `IsSandbox = false`, any other edition | **Production** |
| Any field missing, `undefined`, `null`, or the alias does not resolve | **Production** (fail closed) |

**Sandbox type matters.** Full and Partial Copy sandboxes hold copies of production records. Developer and Developer Pro do not. Read the type from the production org (Setup > Sandboxes, or Tooling `SandboxInfo` / `SandboxProcess`). Until the type is confirmed, treat a sandbox as a copy sandbox for data-safety purposes (section 3).

**Resolve the Org Id, not just the alias.** Two aliases can point at the same production org under two logins; a gate keyed only on alias names can be bypassed that way.

Announce the result before doing anything else:

```
Target : <alias>  (Org Id 00D...)
Type   : SANDBOX - Developer Pro  (isSandbox: true, confirmed from SandboxInfo)
Mode   : free to deploy after validate; destructive changes still stop
```

If the alias does not resolve, or the evidence conflicts, stop and ask which org is meant.

## 2. Production gates

These apply to production, Developer Edition orgs other people use, and any copy sandbox you have been told to treat as production.

| Gate | Rule |
|---|---|
| Validate first | Run a check-only deploy (`sf project deploy validate` or `start --dry-run`) before every deploy, then quick deploy that validation. See sf-deploy |
| Test level | `RunSpecifiedTests` with a named list. Never `RunLocalTests` or `RunAllTestsInOrg` blindly: orgs often carry failing managed-package or legacy tests you do not own |
| No loosening | Never `--ignore-conflicts` or `--ignore-warnings`; never retry a failed deploy by loosening flags. Fix the cause |
| Human confirmation | A person types an explicit confirmation that names the target org (alias or Org Id) for that specific deploy. "yes", "go" or "looks good" to an adjacent question is not consent. Passing tests are not consent |
| Destructive changes | Stop for confirmation in **every** org, sandbox included. List exactly what will be deleted |
| Data writes are separate | A deploy confirmation never covers anonymous Apex, data loads or permission-set assignments. Each needs its own confirmation naming the org, object, filter and expected count |
| Report on evidence | Nothing is "deployed" until the deploy Id reads `Succeeded`; nothing is "done" until it is verified (sf-verify) |
| One org at a time | Never loop a deploy or data script across several orgs |

Sandbox and scratch orgs: proceed without a confirmation prompt, except for destructive changes and copy sandboxes.

Never write credentials, tokens or secrets into generated source, scripts, logs or commits.

## 3. Record-data safety

Treat any org holding real records (production and copy sandboxes) as holding sensitive data (PII, and where relevant PHI or financial data).

- Prefer metadata queries and `COUNT()` over selecting record fields. When you must read records, select Ids and the fewest non-sensitive fields that answer the question.
- Do not paste record values into chat, commits, test fixtures, scripts or documentation. Test data is invented.
- Do not export bulk record data to local files unless the task requires it and the owner agreed; delete working copies afterwards.
- Never create test records in production without the owner's go; delete any you create and re-query by Id to prove they are gone.
- If the org's data class is unclear, ask. Follow the organisation's own data policy where it is stricter than this list.

## 4. Read before you write

- **Retrieve before every redeploy.** Retrieve the current org copy of each component (pages, layouts, flows, permission sets, custom metadata records, reports) in this session and build from it. The repo copy and a name search are not a retrieve: App Builder saves and other people change the org without touching the repo.
- **Never deploy a partial PermissionSet, PermissionSetGroup, Profile or CustomObject file.** These deploy as a full replacement: any grant the file omits is removed, and validate does not warn. Retrieve the full file, change only the needed lines, diff against the retrieve. See sf-deploy for the count check.
- **Never commit a lone-profile retrieve.** A Profile retrieved alone holds only permissions for components in that same retrieve.
- **Field lists come from the org describe, not the repo folder** or memory.
- **Probe every query before a script depends on it.** Some objects are Tooling-only (`Flow`, `FlowDefinition`, `CustomField`, `DeployRequest`); some reject `OR` in `WHERE`.
- **List downstream impact from the org** (`MetadataComponentDependency`, roll-up configuration, callers) before proposing a semantic change to a field or class.
- **Read the WHERE clause of every DML script out loud.** Check `LIKE` patterns for over-matching, hardcoded record Ids, and order-dependent audit/cleanup script pairs. A delete needs an exact-count guard that aborts on a mismatch, and children/lookups are listed first.
- **Compile-check data scripts before the approved run**: run the read-and-guard half alone, ending in a deliberate throw after the count check.

## 5. Silent failures

These report success and change nothing, or change the wrong thing. A green result is not evidence; assert against the org afterwards. The full catalog with fixes is in `references/silent-failures.md`. The ones that bite most:

| Trap | Check |
|---|---|
| Metadata deploys carry no FLS | Grant on a permission set, assign it, verify by explicit field list |
| Partial permission file strips grants | Full-file base, count before and after |
| Flow deployed inactive in production, or as `InvalidDraft` | Read `FlowDefinitionView.ActiveVersionId` and Tooling `Flow.Status` after deploy |
| Tooling PATCH on `FlowDefinition` "activates" nothing | Activate through Metadata API `FlowDefinition.activeVersionNumber` |
| Formula or flow compares a picklist literal that does not exist | Check every literal against the live describe |
| `--tests Class.method` on a deploy runs 0 tests and is green | Pass class names; check `numberTestsTotal > 0` |
| Destructive deploy reporting partial success | Destructive deploys are atomic: nothing was deleted |
| Anonymous Apex throws after DML | Everything rolled back, yet debug lines show; check `result.success` and re-query |
| `FieldDefinition` "not found" | It hides fields without FLS for the running user; confirm with Tooling `CustomField` |
| Admin testing passes | Admins see every tab and run every class; test as a non-admin |
| Empty stderr | `sf --json` reports failure in the JSON body; read `status` and `result` |

## 6. Report only what you tested

- A status word ("deployed", "fixed", "verified", a count) is written after its evidence is read, never before. Copy Ids from the tool output, never from memory.
- A claim names its environment: org, user it ran as, record, tool. Variants not tested are listed as "not tested".
- A "does not exist" or zero-row result that drives a conclusion is re-run alone, and counts come from SOQL `COUNT()`.
- A cause inferred from aggregates is a hypothesis; name the query that would confirm it and run it when it is a read.

## 7. Do not answer platform questions from memory

Salesforce ships three releases a year. Verify version-, API-, limit-, pricing- or retirement-shaped answers against current documentation before advising. Examples worth checking each time: Connected App creation versus External Client Apps, and the retirement timeline of the OAuth username-password flow.

## 8. Document metadata

Give every custom field, object, flow, validation rule, permission set and record type a description that says why it exists and what depends on it, not a restatement of the label. Validation rules get an end-user-readable error message. Keep descriptions within the 255-character limits that apply to several types.

## Tools

The Salesforce DX MCP server (`@salesforce/mcp`) and the `sf` CLI both work; tool names vary by server version.

| Need | MCP tool | CLI |
|---|---|---|
| Classify | `list_all_orgs`, then `run_soql_query` on `Organization` | `sf org list --json` |
| Resolve user | `get_username` | `sf org display --target-org <alias>` (connection only) |
| Tooling query | `run_soql_query` with the Tooling API option | `sf data query --use-tooling-api` |

Whichever tool runs the deploy, production still goes validate-first with a named test list and a typed confirmation.

## Related skills

sf-router (picks the skill), sf-deploy (the only path for org writes), sf-verify (proves it landed), sf-fix (defects), sf-metadata-traps (build-time traps), sf-org-context (org facts for a repo).

## If you are unsure

Stop and ask. A question costs a minute; acting on the wrong org, exporting sensitive data or deploying unvalidated to production costs far more.

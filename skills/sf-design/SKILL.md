---
name: sf-design
description: Turn requirements, a discovery doc or a change request into a machine-readable Salesforce solution spec (solution-spec.yaml) covering objects, fields, record types, layouts, flows, permission sets and sharing, with an owner and requirement reference on every resource. Use for "design the solution", "spec this out", "turn these requirements into a build spec", "what's the data model for X", "how should we integrate X", or when a decision changes after the design was approved.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce solution design

Produce one artifact: `solution-spec.yaml`. It is the contract between the person who approves the design and everything that is built from it. Once it is approved, `sf-build` generates source from it mechanically and `sf-deploy` ships that source, so every judgement call belongs here, in writing, not in the build.

```text
requirements ─► sf-design ─► review + approval ─► sf-build ─► sf-deploy ─► sf-verify
                    ▲                                  │
                    └──── change request (decision changed after approval)
```

Read `sf-guardrails` before any org call. Use `sf-best-practices` for the tier and Flow-vs-Apex choices below.

## When to use

- "Design the solution" / "spec this out" / "turn these requirements into a build spec"
- "What's the data model for [feature]"
- "How should we connect [system]" (run the integration preflight first)
- An approved design must change because a stakeholder decision changed

A fix list or a set of build prompts is not a spec. Translate each item into a spec resource with a requirement reference, then design from it.

## Workflow

### 1. Ready check

List the requirements in scope, each with a stable id (`REQ-001` style or whatever the team uses). If a requirement depends on an unresolved business decision (a routing rule, an approver, a naming rule, a fee or compliance rule), stop and list those decisions. Do not design around an open decision; record it under `openQuestions` with what it blocks.

### 2. Establish the target

- Target org alias, confirmed from the org list (`sf org list` or the MCP org tools), never assumed.
- Whether this extends an existing org (usual case) or is a fresh build.
- Installed managed packages and their namespaces in scope. Use each package's own objects and vocabulary; never mix vocabularies from different packages.

### 3. Read the current org before designing against it

Describe only what is in scope. A full describe of a large object floods the context; ask for field lists, not everything. Read:

- Objects and fields already present, searched **by concept as well as by name** (labels, help text, row counts). Reuse before you create.
- Record types, active validation rules and existing automation on the target objects. Read what each named flow or trigger actually writes, not what its name suggests.
- Live picklist literals for every value the design writes, filters or tests, per record type.
- Assignees as roles, queues or public groups that exist. Never design around a named user.
- Current permission sets, permission set groups and the sharing model (OWD) of each object.

Tools: `run_soql_query` (Salesforce DX MCP server) or `sf data query`; `retrieve_metadata` or `sf project retrieve start` for the files; `sf sobject describe -s <Object>` for field lists. Tool names may vary by server version.

This read informs the design. It is not proof: `sf-verify` re-checks every element against the live org before approval.

### 4. Integration preflight (before recommending any integration pattern)

| Check | How | Stop if |
|---|---|---|
| User licences | `SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense WHERE Status='Active'` | The pattern needs an object the licence lacks (Platform licences have no Lead) |
| Lead use and Person Accounts | Person Account record types; whether users work Leads at all | The pattern creates or converts Leads in an org that does not use them |
| Existing integration fields | Describe target objects for the vendor's Ids | You are about to create a field that exists |
| Auth pattern | Inbound: External Client App (or Connected App where ECAs are not available). Outbound: Named Credential + External Credential | The design uses username-password flow or hard-coded secrets |
| Callout user licence | The user who runs the callout can use the External Credential principal | The callout runs as an API-only integration user: price a Platform licence instead |
| Validation rules on every written object | Read active rules and the companion fields they require | The integration writes a guarded value without its companion fields (a partial-success DML drops the row silently) |
| Direction of each record type | Ask which system originates each record (payments, invoices, contacts) | Direction is assumed from a code comment; mark it UNCONFIRMED until answered |
| Vendor-side permissions and tier | The integration account can see the objects and create API keys; the vendor feature is in the customer's tier | It cannot: ask for the access before creating any key or token |
| Native connector behaviour | Vendor docs: which Salesforce objects it can create | It only creates objects the org does not use |

Record the results under `integrations:` with the time each check ran.

### 5. Map requirements to the lowest-complexity mechanism

| Need | Prefer | Avoid unless justified |
|---|---|---|
| Store a value | Custom field | New object |
| Derive a value | Formula or roll-up summary | Flow or Apex that writes a field |
| Branch a process | Record-triggered flow | Apex trigger |
| Restrict visibility | Permission set + FLS | Sharing rules or code |
| Many related items | Child object | Long text blob |
| Inbound create from another system | Composite REST upsert on an external Id | Custom Apex REST endpoint |
| Outbound update | Record-triggered flow, async path, HTTP callout via Named Credential | Apex callout class |

Every new custom object and every Apex class carries a written `justification`. When a resource reuses an existing class, flow or integration, cite the reused code by `file:line` and state its mechanism from the code itself. The mechanism decides who needs access, so a wrong summary produces a wrong permission plan.

### 6. Write the spec

Envelope: `apiVersion` / `kind` / `metadata` / `spec` / `status`. Use `kind: SolutionSpecDelta` for changes to an existing org (the normal case) and `SolutionSpec` for a fresh build. Keep `resources[]` flat; dependency order is computed by `sf-build`, not authored. Every `type` is a real Metadata API type name.

Required on every resource:

| Key | Content |
|---|---|
| `type`, `name`, `op` | Metadata type, API name, `add` / `modify` / `remove` |
| `description` | Purpose and consumer, written for a future admin; becomes the metadata description |
| `requirements` | Requirement ids this resource serves (drives coverage tables) |
| `owner` | The role who signs off this automation or access change; for an approval step, the approver role, confirmed to exist |
| `decisions` | Decision references (who decided, when) this resource depends on |
| `sensitive` | `true` for fields that may hold regulated or sensitive data (PII, PHI, financial); over-mark rather than under-mark |
| `exists` | `true` when reused; then cite where it was found |

Fixed in `spec` before approval:

| Item | Content |
|---|---|
| `naming` | Prefix rule (or none), API name pattern per type, flow, report and folder naming, label style. Every API name the build creates must be derivable from it |
| `referenceUI` | For user-facing change: the existing page, component or pattern to match, and the UI technology (Lightning page, Dynamic Forms, screen flow, LWC) read from the design source itself |
| `goal` | The goal in the stakeholder's words plus one "this is not" line |
| `approvers` | Every approval step's approver role |
| `integrations` | Preflight results, create and write-back mechanisms, auth pattern, vendor-side owner |
| `openQuestions` | Each with `[NEEDS CLARIFICATION]`, owner, and a `blocks:` list of resources |

A short example is in `references/example-spec.md`.

### 7. Test every uniqueness and dedupe key

For each unique field, external Id or match key, write the cardinality it assumes (one file per expense, one record per source row) and test every decision against it. A decision that allows more (several files, re-runs, re-parenting) needs a key at the right grain, usually on the child.

### 8. Builder check and hand-off

Have a fresh reader (a subagent with none of this context) read the spec as a builder who cannot ask questions and list only the questions where a wrong guess would change the build. Sort each: answered in the spec (cite it), unknown (add to `openQuestions`), or a design decision for the approver. Then:

1. Run `sf-verify` in reality mode: every field, picklist literal, record type, flow target, assignee and permission in the spec checked against the live org (metadata and `COUNT()` only).
2. Present the summary: objects touched, fields added, automation created (with owners), reused vs new, sensitive field count, open questions, builder-check count.
3. Wait for explicit approval of a named spec version. Record who approved and when in `status`.

Offer next: `sf-critic` on the spec, `sf-build` after approval.

## Change control after approval

A changed decision after approval is a change request, not an edit. Pause the affected resources, write a change entry (affected requirements and resources, cost in build items or hours, decider, date the decision changed), and get an explicit accept, defer or reject. On accept, issue spec version n+1: mark changed resources with a revision suffix, keep the old row struck through, and re-verify only the new and changed elements. A built item no longer needed gets an explicit `op: remove`, never a silent deletion.

## Hard rules

- Never design past an open decision or a gap; it goes to `openQuestions`.
- Never invent an API name, and never add one that already exists. Check by name and by concept.
- Run the integration preflight before recommending any integration pattern.
- Every resource has `description`, `requirements`, `owner` and `decisions`. An automation with no owner, or an approval step with no confirmed approver, is not approvable.
- Every `sensitive: true` field has an explicit field permission entry in a permission set.
- Custom Apex and new objects need written justification. Declarative first.
- Assignees are roles, queues or groups, never named users.
- The spec is the contract: nothing is built that is not in it, and it is never amended silently.

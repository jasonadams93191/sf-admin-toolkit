---
name: sf-deploy
description: Validate and deploy Salesforce metadata safely - classify the org, stop on destructive changes, validate first with RunSpecifiedTests, quick deploy, activate flows correctly, complete the visibility chain, and write a deployment manifest; also governs bulk data changes. Use for "deploy this", "push to prod", "validate", "quick deploy", "activate the flow", "backfill these records".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce deploy

The one path for writing metadata to an org. Read sf-guardrails first; its classification and production gates apply to every step here.

## Tools

Use the Salesforce DX MCP server (`@salesforce/mcp`) where it fits, or the `sf` CLI. Tool names vary by server version.

| Step | MCP tool | CLI |
|---|---|---|
| Classify | `list_all_orgs` | `sf org list --json` |
| Retrieve | `retrieve_metadata` | `sf project retrieve start` |
| Static checks | `run_code_analyzer`, `scan_apex_class_for_antipatterns` | `sf code-analyzer run` |
| Validate | - (use CLI if the MCP deploy cannot run check-only with named tests) | `sf project deploy validate` / `start --dry-run` |
| Deploy | `deploy_metadata` (sandbox and scratch) | `sf project deploy quick` / `start` |
| Tests | `run_apex_test` | `sf apex run test` |
| Read-back | `run_soql_query` (Tooling option) | `sf data query --use-tooling-api` |

**Production always goes validate-first with a named test list**, whichever tool runs it. If a tool cannot do a check-only validation, use the CLI for that org.

## 0. Session start

1. Repo state: `git status` clean, on the intended branch, recent commits read. Do not deploy from a loose folder.
2. Deploy queue: query recent `DeployRequest` rows (Tooling) for the target. Another deploy in progress, or one in the last 15 minutes that is not yours, means someone else is working there: coordinate first.
3. Drift: retrieve every component you are about to change and diff against the repo. Build from the org copy.

## 1. Classify the target

Per sf-guardrails section 1: `sf org list --json`, corroborated by `Organization.IsSandbox` / `OrganizationType`, Org Id resolved, sandbox type confirmed. Missing or unclear means production. Announce the classification before continuing.

## 2. Destructive changes stop in every org

If `destructiveChanges.xml`, `destructiveChangesPre.xml` or `destructiveChangesPost.xml` exists and is non-empty, stop - in a sandbox too:

```
STOP: destructive changes - nothing deployed yet
Org     : <alias> (<type>)
Deletes : CustomField  My_Object__c.Legacy_Flag__c
          ApexClass    OldHandler
Data in deleted fields is lost. Confirm these deletions to continue.
```

- Deploy destructive changes separately from additive ones, after their confirmation.
- Destructive deploys are atomic. A partial-success message means nothing was deleted.
- Flow deletes name every version (`My_Flow-1`, `My_Flow-2`); only inactive versions with no paused interviews delete. Deactivate in one deploy, delete in the next.
- Retiring an automation: list everything that references it and everything it calls before removing it.

## 3. Validate first

```bash
sf project deploy validate \
  --target-org <alias> \
  --source-dir force-app/main/default/classes/MyService.cls \
  --source-dir force-app/main/default/classes/MyServiceTest.cls \
  --test-level RunSpecifiedTests \
  --tests MyServiceTest --tests MyCallerTest \
  --json
```

**Choosing tests - by search, never memory:**

- For each changed class, every test class that references it (grep `@IsTest` classes for the name).
- For a shared class, trigger or flow: its callers (Tooling `MetadataComponentDependency` by `RefMetadataComponentId`, plus a repo grep) and every test that inserts or updates the object a record-triggered flow or validation rule guards.
- Each class and trigger in the package needs 75% coverage **from the named tests alone**. Map every deployed class to a covering test.
- `--tests` takes class names, one per flag. `Class.method` runs 0 tests and reports green.

**Never on production:** `RunLocalTests` or `RunAllTestsInOrg` as a deploy test level (they fail on managed or legacy tests you do not own), `NoTestRun` with Apex in the package, `--ignore-conflicts`, `--ignore-warnings`.

**Before launching the validate:**

| Check | Why |
|---|---|
| Files named explicitly | A folder path sends every file in it |
| New fields read with `WITH USER_MODE` ship first, with their FLS | The test user has no FLS on fields deployed in the same package |
| New or changed test classes validated alone first | Separates test-assumption failures from code failures |
| Class/trigger names at most 40 characters; no reserved words as identifiers | Static analysis passes them; the compiler does not |
| Descriptions and messages within length limits (255 for most descriptions, 40 for some labels) | Fails the deploy late |
| Scheduled or queued Apex referencing classes in the package | The org refuses the deploy while those jobs are pending |
| Flow changes carry their `FlowDefinition` (section 6) | Otherwise tests run against the old active version |
| Permission files pass the full-file count check | See `references/recipes.md`, permission count check |
| Static analysis run on changed Apex and LWC | `run_code_analyzer` / `scan_apex_class_for_antipatterns`; fix severity 1-2 findings |

Record the validate Id, tests run and per-class coverage. If the validate fails, report the component errors and stop; do not retry by loosening flags.

## 4. Branch on org type

**Sandbox or scratch:** quick deploy the validation (section 5), or `deploy start` with the same tests.

**Production:** stop and ask for an explicit typed confirmation naming the org. Show:

```
PRODUCTION DEPLOY - confirmation required
Org         : <alias> (Org Id 00D..., PRODUCTION)
Components  : 9 (3 fields, 1 flow, 2 permission sets, 3 layouts)
Validation  : 0Af... passed, 42 tests, 0 failures
Destructive : none
Queue       : no other deploys since validation (checked hh:mm)
Type the org alias to deploy.
```

Accept only the typed alias (or Org Id). "yes", "go" or "ship it" is not a confirmation. Record who confirmed and when in the manifest.

## 5. Quick deploy - straight after the validate

Any later deploy to the org invalidates a validation, including another person's. Only the newest validation is quick-deployable.

1. The validation must have run more than 0 tests; otherwise use `deploy start` with the same flags.
2. Immediately before, query `DeployRequest` for anything created after the validation (not Failed or Canceled). Any hit: skip quick deploy and run `deploy start` with the identical tests from the same commit.
3. Quick deploy with the job Id (never `--use-most-recent` in scripts):

```bash
sf project deploy quick --job-id <validateId> --target-org <alias> --json
sf project deploy report --job-id <deployId> --target-org <alias> --json
```

4. Queued or Pending is not deployed. Poll until `Succeeded` or `Failed`. After a timeout, query `DeployRequest` before relaunching so two deploys do not stack.

## 6. Flow activation

Production deploys flow versions inactive. A Tooling PATCH on `FlowDefinition` reports success and changes nothing.

1. Before: read `ActiveVersionId` and `LatestVersionId` from `FlowDefinitionView`. Never trust `<status>` in the repo file.
2. Check every picklist literal the flow compares or writes against the live describe and record-type value assignments.
3. Deploy the version; confirm Tooling `Flow.Status` is not `InvalidDraft`.
4. Activate through Metadata API `flowDefinitions/<Flow>.flowDefinition-meta.xml` with `activeVersionNumber` (0 deactivates).
5. To validate with the flow active, convert to mdapi, add the `FlowDefinition` to `package.xml`, and validate that package.
6. After: re-read `FlowDefinitionView`; `ActiveVersionId` must be the intended version. Record both Ids.

Commands are in `references/recipes.md`. If managed-package automation recalculates the objects you deploy against, capture a sample of values before, deactivate only what you must, and compare after.

## 7. Complete the visibility chain

A green deploy is not a usable feature. Every link must hold, or users "can't see it":

| # | Link | Fails as |
|---|---|---|
| 1 | Field or component exists | Deploy error |
| 2 | FLS on a permission set (explicit field list) | Invisible everywhere, silently |
| 2b | Permission set group recalculated (`Status = Updated`) | Stale access, silently |
| 3 | Permission set assigned to active users | Invisible to those users |
| 4 | On the page layout or Lightning record page | Not on the record page |
| 5 | Layout / page assigned to profile, app and record type | Wrong page shown |
| 6 | Apex class access for every controller (full list) | Component error for non-admins |
| 7 | Tab visibility for every new tab | No tab for non-admins |
| 8 | Named/external credential principal access for callouts run as users | Callout fails for staff |

Then one check as a non-admin user. Admins see every tab and run every class. A permission set assigned to zero active users is a failed deploy. Queries: `references/recipes.md`; full proof: sf-verify.

## 8. Report and record

Do not commit, update status or say "deployed" until the deploy Id reads `Succeeded`. Then:

1. Retrieve what landed and diff against the repo (ignore whitespace and number-format noise such as `300` vs `300.0`).
2. Commit with the validate and deploy Ids copied from the JSON.
3. Write one manifest per deploy, e.g. `deployments/<alias>-<YYYY-MM-DD-HHmm>-<change>.md`, started when the validate passes: org and type, validate and deploy Ids, tests and coverage, confirmation (who, when), commit, components, flow active/latest versions, visibility-chain results, where to find it in the UI, manual steps. Template in `references/recipes.md`.
4. Offer sf-verify. When the change stamps, creates or links records, or changes access, the consuming-user read-back is owed, not optional.

After a day of production deploys, run the full local test suite once as a test run (`sf apex run test --test-level RunLocalTests --code-coverage`), not as a deploy flag, and fix failures before the next deploy.

## 9. Bulk data changes

Backfills, re-saves and data fixes over more than a handful of records:

1. Deploy the logic first so new records stay correct.
2. Dry run: the same script with DML disabled and the same WHERE clause, reporting records in scope, held back (with reason) and expected changes.
3. Write proof, held and undo files (Ids plus prior values of every field the script, or automation it fires, can change). Keep sensitive values out.
4. Production or copy sandbox: typed confirmation naming org, object, filter and dry-run count.
5. Run one proof record, then the rest. Use `--json`, check `result.success`.
6. Re-query and compare with the dry run. Roll-ups onto shared parents: group by parent with a savepoint per group.
7. Record counts and files in the manifest.

## Hard rules

- Classify first; unresolved or unclear org = production = stop.
- Validate before every deploy, every org. Quick deploy back to back.
- `RunSpecifiedTests` on production. Never loosen flags to get green.
- Destructive changes stop everywhere and deploy separately.
- Production needs the typed org alias for that deploy; data writes need their own.
- Never deploy partial permission, profile or object files; retrieve before every redeploy.
- Activate flows only through Metadata API `FlowDefinition`; confirm in `FlowDefinitionView`.
- Not done until the visibility chain holds and the manifest is written.

Related: sf-guardrails, sf-build, sf-verify, sf-fix, sf-metadata-traps, sf-security-performance-review.

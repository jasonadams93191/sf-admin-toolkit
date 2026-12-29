---
name: sf-verify
description: Prove a Salesforce deploy actually worked against the live org - field existence via Tooling API, FLS as a granted-field list diffed against intent, class and tab access, active flow version, live picklist values, behaviour as a non-admin user, regression sweep and drift - and write one dated report per run. Use after any deploy, or for "verify the deploy", "did it land", "why can't users see the field", "check FLS".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce verify

A deploy reporting success proves the metadata was accepted, not that anyone can use it or that it behaves. This skill asserts against the live org. It never auto-fixes; it reports and hands failures to sf-fix or sf-deploy.

Read sf-guardrails first: classify the org, and on orgs with real records read metadata and `COUNT()` rather than record fields.

## Tools

| Need | MCP tool (`@salesforce/mcp`; names vary by version) | CLI |
|---|---|---|
| Org and user | `list_all_orgs`, `get_username` | `sf org list --json` |
| SOQL / Tooling | `run_soql_query` (Tooling option) | `sf data query [--use-tooling-api]` |
| Retrieve for diff | `retrieve_metadata` | `sf project retrieve start` |
| Tests | `run_apex_test` | `sf apex run test`, `sf apex get test` |

## 1. Inputs

- The deployment manifest (sf-deploy): components, intended field list, permission sets, controllers, tabs, flows and versions.
- The requirement or spec the change claims to satisfy, and the role of the real users.
- The org, classified live.

Every component in the manifest implies at least one assertion below. Do not assert what was not claimed; opinions go in a drift section.

## 2. Assertion suite

| Assertion | How | Fails when |
|---|---|---|
| `field_exists` | Tooling `CustomField` by `DeveloperName` + `TableEnumOrId` | No row |
| `fls_set` | `FieldPermissions` by explicit field list, diffed against the manifest (section 3) | A manifest field not granted |
| `object_perms` | `ObjectPermissions` on the set | Missing CRUD |
| `permset_assigned` | `PermissionSetAssignment` with `Assignee.IsActive = true` | Zero active assignees |
| `class_access` | `SetupEntityAccess` for the **full** controller list | Any controller missing |
| `tab_visible` | `PermissionSetTabSetting` for every new tab | Tab on no granting set |
| `field_on_layout` | Retrieve the layout or Lightning page | Field absent |
| `layout_assigned` | Retrieve profile layout assignments / page activations | Wrong page for profile x record type |
| `flow_active_version` | `FlowDefinitionView` + Tooling `Flow.Status` | Wrong active version or `InvalidDraft` |
| `literals_valid` | Live `PicklistValueInfo` vs every literal in flows and formulas | Literal missing |
| `record_type_exists` | `RecordType` query, plus assignment to profiles or sets | Missing or unassigned |
| `owd_correct` | Tooling `EntityDefinition.InternalSharingModel`, `ExternalSharingModel` | Not as designed |
| `description_filled` | Retrieved metadata `<description>` | Blank on a custom component |
| `effective_access` | Run as the real user's role (section 4) | Path fails for that user |
| `behaviour` | Exercise each requirement end to end (section 5) | Wrong outcome |

Queries for each are in `references/queries.md`.

### Existence: two misses before "does not exist"

A hit on Tooling `CustomField` is a pass. `FieldDefinition` hides fields the running user has no FLS on, so a miss there means "not visible to this user", not absent. A "does not exist" finding needs both `CustomField` and `FieldDefinition` to miss, and names both queries. Search by exact `DeveloperName`, not a `LIKE` on one object.

### Flows

Key on `ActiveVersionId`, not `IsActive` (which only means the latest version is active).

| Result | Verdict |
|---|---|
| `ActiveVersionId` = the version this deploy intended, `Status` not `InvalidDraft` | PASS |
| Active version is older | FAIL - activation did not land |
| Deployed version is `InvalidDraft` | FAIL - deployed green, broken |
| `ActiveVersionId <> LatestVersionId` | WARN - a newer draft exists |
| Repo file says Active | Not evidence |

### Picklist literals

Collect every literal compared to a picklist or record type in flow entry criteria, decisions, formulas, record lookups and validation rules (`ISPICKVAL`, `TEXT(x) = "..."`, `CASE`). Compare with the live describe. No match: FAIL (the branch can never fire). Inactive value only: WARN. Run it before activation and again after deploy.

### Class access and tabs

Query the whole list at once and compare row counts with the list length. A query on one controller name is not this assertion. Profile-owned permission sets appear with generated names; read `Parent.Profile.Name`.

## 3. FLS gap check - a set difference

There is no query for "fields with no FLS". Compute it:

1. List fields per object from Tooling `CustomField` (not `FieldDefinition`).
2. Remove required and master-detail fields (they have no `FieldPermissions` rows); map Person Account `__pc` fields to `Contact.__c`.
3. Query `FieldPermissions` for the relevant sets by explicit field list. Never filter by date: there is no `CreatedDate`, and a date filter returns zero rows silently.
4. Report the granted field list against the manifest list, both directions:

| Difference | Verdict |
|---|---|
| In manifest, not granted | FAIL - name each field |
| Granted, not in manifest | WARN - out-of-plan grant or stale manifest |
| Equal | PASS - "granted = manifest (n fields)" with the list |

5. Access through a permission set group: assert on member sets and confirm `PermissionSetGroup.Status = 'Updated'` first.

Report field names, never just a count. A field holding sensitive data with no FLS on any intended set is a critical finding, reported first. On large objects, chunk queries by object to stay under row limits.

## 4. Effective access - as the real user

Admins bypass the two things most likely to be wrong. For each requirement:

1. Name the consuming role and read what its active users hold: profile, permission sets, groups.
2. Compute the union: class access, FLS, tab visibility, record page assignment, report folder access. A grant only on System Administrator is a FAIL. Confirm per user with `UserFieldAccess` where useful.
3. Exercise it once as that role: a `System.runAs` test with an invented user on that profile and sets, or a page load as an existing test user in a fresh session.
4. Cover every user the code path runs as: integration user, site guest, Automated Process. Prove each with `System.runAs` or one live event read back.
5. After any permission-file deploy, check one user of each group that held the set against what it held before. Any unplanned loss is CRITICAL.

Note: "Manage Reports in Public Folders" or View All Data sees every public folder whatever the sharing; name holders before calling a folder restricted.

## 5. Behaviour - structure is not behaviour

| Requirement | Test |
|---|---|
| Field auto-populates | Create the triggering record; read the value |
| Flow routes or assigns | Create the record; confirm outcome and assignee |
| Validation blocks | Attempt the invalid save; confirm the message |
| Formula or roll-up | Create inputs; confirm the computed value |
| Integration fires | Trigger it; confirm the downstream record |
| Flow activation | BEFORE/AFTER in the same org state; the diff must equal the intended change, nothing more |
| Bulk | 200 invented records through every trigger and record-triggered flow touched |
| Record creates, stamps or links | After the first real event, `COUNT()` the consumed field; 0 is FAIL, none yet is `owed` |

Run as the consuming role. Set `RecordTypeId` explicitly on test records. Use invented data, delete it afterwards and re-query by Id. Anonymous Apex runs with `--json`; check `result.success` and re-query. No test records in production unless the owner agrees.

## 6. Regression sweep and drift

- Existing tests on affected objects; the adjacent path; boundaries (null, missing related record, other record types); bulk.
- Shared class or flow: its callers' tests.
- Before blaming the change for a failing test, check `ApexTestResult` history; a failure that predates the change is marked pre-existing.
- When a change makes a field never blank (default, backfill), grep flows, formulas, validation rules and Apex for blank/null branches on it; a branch that can no longer fire is a FAIL unless retired on purpose.
- Drift: compare org against spec (in spec not org, in org not spec, different). Compare org against repo: retrieve tracked components (managed layouts by name, never a lone Profile), `git diff -w`, discard whitespace and profile noise and say how much. App Builder saves leave no `DeployRequest`; read `lastModifiedDate` too.
- State what you tested and what you did not.

## 7. Report - one per run

Write one dated report per verification run, e.g. `verification/<alias>-<YYYY-MM-DD-HHmm>.md`. A re-run after a fix writes a new report; never leave a summary that later sections contradict.

```
Verification - <alias> (<type>) - <YYYY-MM-DD hh:mm TZ>
Manifest: <path>   Deploy: 0Af...   Commit: <sha>   Counts as of: hh:mm
PASS 24   FAIL 2   WARN 1   LIMIT 1   SKIP 1

CRITICAL
  x fls_set  My_Object__c.Sensitive_Field__c  no FLS on My_Perm_Set
FAILURES
  x flow_active_version  My_Flow  active v3, this deploy created v4
  x class_access  My_Perm_Set  2 of 3 controllers; missing MyController
WARNINGS
  ! fls_set  granted, not in manifest: My_Object__c.Old_Note__c
LIMITS
  ~ <assertion>  <what could not be shown and what would show it>
DRIFT / REPO DRIFT
  ! ApexClass MyHelper  in org, not in repo
SKIPPED                       To close it
  - behaviour (req 3)         needs a test user on the Support profile
NOT TESTED
  - <variants not run>
```

| Verdict | Meaning |
|---|---|
| PASS | Asserted against the live org and held |
| FAIL | Asserted and did not hold |
| WARN | Held, with a risk worth a decision |
| LIMIT | Platform or tooling could not show it; say what would |
| SKIP | Not run; give the reason and what closes it. Not a pass |
| owed | Waiting on the first real event. Not a pass |
| pre-existing | Qualifier on a FAIL or WARN that predates the change, with evidence |

Stamp counts with the time read; re-run a sample before publishing if others are writing to the org. After a fix deploy, re-run every assertion it touches, including assignments (a regenerated set can drop them).

## Hard rules

- Verify against the org, never the deploy log, the repo file or a code review.
- "Does not exist" needs two misses.
- FLS is a field list diffed both ways, never a count.
- Class access is the full controller list; tabs need a granting set.
- Prove access as the consuming role, including integration and guest users.
- Structural pass is not a behavioural pass.
- A sandbox result does not prove production.
- Skips and limits are stated honestly; never auto-fix production.

Next steps to offer: failures to sf-fix; drift to sf-deploy (retrieve and commit) or a spec update; all green to the owner for sign-off. Related: sf-guardrails, sf-org-audit, sf-test-data-seed.

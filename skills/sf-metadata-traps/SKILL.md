---
name: sf-metadata-traps
description: Lookup table of Salesforce metadata, deploy and data-load traps that fail silently or pass validation and then break in front of users — flows, Lightning pages and App Builder, reports and dashboards, custom metadata and roll-ups, permissions and FLS, platform events and integrations, deploy mechanics and Apex compile traps, bulk data loads, LWC. Use before building, deploying or loading data, or when "the deploy succeeded but nothing changed".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce metadata, deploy and data-load traps

Each trap here either failed silently or passed a validate and then failed for users. This skill is a lookup table, not a procedure: `sf-build`, `sf-deploy` and `sf-verify` own the procedures, and `sf-guardrails` owns org safety rules. When a row conflicts with current Salesforce documentation, the documentation wins; note the drift.

Behaviour can change between releases and API versions. Treat each row as "check this", and confirm against the target org before relying on it.

## How to use

| When | Read |
|---|---|
| Before authoring a flow | `references/flows.md` |
| Before editing a Lightning page, layout, quick action or list view | `references/ui-pages.md` |
| Before building or porting reports and dashboards | `references/reports-dashboards.md` |
| Before touching custom metadata, custom settings or roll-up tools | `references/cmdt-rollups.md` |
| Before every deploy that ships fields, permission sets, tabs or classes | `references/permissions.md` |
| Before changing an integration, platform event or callout | `references/events-integrations.md` |
| Before every deploy; when a deploy "succeeded" but the org did not change | `references/deploy-mechanics.md` |
| Before Apex is validated (compile traps static analysis misses) | `references/apex-compile.md` |
| Before any backfill, bulk load or data script | `references/data-loads.md` |
| Before shipping an LWC | `references/lwc.md` |

## The ten traps that cost the most

| Trap | What happens | Rule |
|---|---|---|
| Deploying a partial PermissionSet, Profile, Layout or object file | The deploy replaces the whole component; users lose access or customizations | Retrieve the full file from the org, change only the intended lines, compare grant counts before and after |
| Metadata deploys grant no FLS | New fields are invisible to everyone but admins | Ship field permissions explicitly; verify with a `FieldPermissions` query by field list |
| Flows deployed to production land inactive | A deploy with status Active leaves the flow inactive; a quick action behind it disappears with no error | Deploy as Draft, check it is not `InvalidDraft`, activate through `FlowDefinition` (`activeVersionNumber`), then query `FlowDefinitionView.ActiveVersionId` |
| `InvalidDraft` is silent | Validate and deploy both pass with a broken flow | Query the flow version status after every flow deploy |
| App Builder saves leave no deploy record | Deploying an older page file overwrites someone's recent UI change | Read `LastModifiedDate` right before deploy; retrieve fresh and overlay additions only |
| Testing as System Administrator | Hides missing class access, tab visibility and FLS | Confirm every release as one real non-admin user |
| A validate that ran 0 tests | Reports green; cannot be quick-deployed; proves nothing | Check `numberTestsTotal` > 0 |
| An empty or failed query read as "zero rows" | Inserts duplicates, or concludes a user lacks access | Treat a failed query as unknown; check the status; re-query by key before inserting |
| Field names typed from memory | Queries and scripts fail or, worse, match nothing | Before the first query on an object, list its fields and copy names from that list |
| A backfill on a field that automation listens to | Flows fire on live records, moving stages and sending emails | List every flow, trigger and roll-up that reads the field; bypass deliberately or plan the effects |

## Adding a trap

When you hit a trap that is not listed, add a row to the matching reference file: the trap (specific condition), what happens (the symptom, including what did not fail), and the rule (what to do instead, with the query or command that proves it). Keep it general Salesforce behaviour; leave out org names, record data and people.

## Tools

The Salesforce DX MCP server (`@salesforce/mcp`) covers most checks here: `run_soql_query` (add Tooling queries where supported), `retrieve_metadata`, `deploy_metadata`, `run_apex_test`, `run_code_analyzer`. The `sf` CLI equivalents are `sf data query [--use-tooling-api]`, `sf project retrieve start`, `sf project deploy validate|start|quick`, `sf apex run test`. Tool names may vary by server version.

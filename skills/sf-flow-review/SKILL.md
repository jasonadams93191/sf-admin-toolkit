---
name: sf-flow-review
description: Review an existing Salesforce flow and report ranked problems with the fix for each. Use for "review this flow", "is this flow safe to activate", "why is this flow slow", "too many SOQL queries", "explain what this flow does", or before activating or handing over a flow.
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# Flow review

Explain what a flow does, find what will break, and say how to fix it. This skill reads only. Fixes go through sf-build and sf-deploy; a flow that is failing for users right now goes to sf-fix.

## 1. Get the version that is running

Read sf-guardrails and classify the org first. Then:

```sql
SELECT ApiName, ProcessType, TriggerType, IsActive, ActiveVersionId, LatestVersionId
FROM FlowDefinitionView WHERE ApiName = 'My_Flow'
```

```bash
sf project retrieve start --metadata Flow:My_Flow --target-org <alias>
```

If `ActiveVersionId` and `LatestVersionId` differ, the retrieve may give you a version nobody is running. Say which version you reviewed. To read the active one, query Tooling `SELECT Metadata FROM Flow WHERE Id = '<ActiveVersionId>'` (one row at a time).

## 2. Run the checker

```bash
python3 <this skill's folder>/scripts/flow_lint.py force-app/main/default/flows/My_Flow.flow-meta.xml
```

It accepts a folder too, and `--json`. Run it before reading the XML: large flows fill the context, and the checker returns only the findings. It covers saves and queries inside loops, missing fault paths, hard-coded Ids, unfiltered gets and deletes, missing entry criteria, same-record updates in after-save flows, sharing bypass and missing descriptions.

It cannot judge intent. Open the elements it names and confirm each finding before you report it.

## 3. Check what the script cannot

| Question | Look for |
|---|---|
| Does it do what the owner thinks? | Restate the flow in 3 to 6 plain sentences and ask the owner to confirm |
| What if a lookup finds nothing? | A Get Records result used without an empty check |
| Will it run twice? | Another flow or trigger on the same object that updates the same record |
| What else runs on this save? | Query `FlowDefinitionView` and Tooling `ApexTrigger` for the object. All of it shares one set of transaction limits |
| Does it work for 200 records at once? | Subflows and Apex actions called in a loop that query or save |
| Do its picklist values exist? | Every value compared or written, against the live describe, for each record type |
| Who can run it? | Screen flows: who has access, and does it run in system mode for guests or external users? |
| Is there a bypass for data loads? | A custom permission or setting checked in the entry criteria |
| What does the user see on failure? | A fault path that ends in a clear message or an alert to someone who will act |

Per-transaction limits to test against: 100 SOQL queries, 150 DML statements, 50,000 rows read, 10,000 rows saved, 10 seconds of CPU. Confirm current values in Salesforce docs.

Known build and activation traps: sf-metadata-traps `references/flows.md`.

## 4. Report

```text
Flow     : My_Flow, version 7 (active), record-triggered after save on Case
Purpose  : <3 to 6 sentences>
Verdict  : SAFE | FIX FIRST | DO NOT ACTIVATE

| # | Severity | Element | Problem | What happens to users | Fix |

Not checked: <what you could not see and why>
Tests to run: <one normal, one empty lookup, one 200-record, one as a non-admin>
```

| Severity | Meaning |
|---|---|
| High | Fails or changes wrong records under normal use, or at 200 records |
| Medium | Fails in a case that will happen eventually, or hides the error |
| Low | Harder to maintain, no effect on users |

DO NOT ACTIVATE needs at least one confirmed High. Never report a checker line you did not confirm.

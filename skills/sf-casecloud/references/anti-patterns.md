# CaseCloud org anti-patterns

Common gaps in CaseCloud orgs, especially plaintiff and personal-injury practices. Use them inside an sf-org-audit run. Report one only when the evidence is there; if the org has solved it another way, say so and move on.

Field and object names below are examples. Firms name their own additions differently, so search by label and data type as well as API name, and check fill rates before calling a field absent.

## Summary

| # | Anti-pattern | Severity guide |
| --- | --- | --- |
| 1 | One record type for every matter stage | Medium |
| 2 | No way to spot stale matters | High for high-volume practices |
| 3 | Stage and status can move freely | Medium |
| 4 | Compliance checkpoints not enforced | High |
| 5 | Damages kept as flat fields on Matter | Medium |
| 6 | Offers and demands not tracked as records | Medium |
| 7 | Default package record page in use | Low |
| 8 | Key participants buried in the junction | Low to medium |
| 9 | No roll-ups on financial children | Medium |
| 10 | Intake facts not captured as structured fields | High |

## 1. One record type for every matter stage

| Part | Detail |
| --- | --- |
| Symptom | Leads, consultations, signed cases and closed cases share one record type and one layout. Intake screens show fields that only matter later; conversion rates between stages cannot be reported |
| Detect | `SELECT DeveloperName, IsActive FROM RecordType WHERE SobjectType = 'advpm__Matter__c'`. One active record type, or several whose layouts and required fields are identical (compare the retrieved layouts) |
| Recommendation | Define record types by practice area and, where useful, by lifecycle stage, each with its own layout, required fields and validation rules. Keep the set small and named for how the firm works |

## 2. No way to spot stale matters

| Part | Detail |
| --- | --- |
| Symptom | Nobody can answer "which open matters have had no activity in 30 days?" without reading files one by one |
| Detect | Describe `advpm__Matter__c` for a last-activity date, a days-since-activity formula or a health status field. If one exists, check its fill rate: `SELECT COUNT() FROM advpm__Matter__c WHERE <field> != null AND <open filter>`. Look for a list view, report or dashboard on stale matters |
| Recommendation | Add a last-meaningful-activity date (kept current by a flow on tasks, notes or key child records), a days-since formula, and a simple health status (for example green, amber, red) set on a schedule. Surface it in a list view and a dashboard component per role |

## 3. Stage and status can move freely

| Part | Detail |
| --- | --- |
| Symptom | A matter jumps from intake straight to a closed stage with nothing recorded in between; stage and status contradict each other |
| Detect | Retrieve validation rules on `advpm__Matter__c` and search for `ISCHANGED(advpm__Stage__c)` or `PRIORVALUE(advpm__Stage__c)` (use the org's real stage field). None found is the finding. Cross-check with a report of stage against status |
| Recommendation | Add stage-gate validation rules that require the fields each transition needs, scoped by record type so one practice area's rules do not hit another. Add a bypass custom permission for data loads |

## 4. Compliance checkpoints not enforced

| Part | Detail |
| --- | --- |
| Symptom | Conflicts check, signed fee agreement and signed medical authorization are tracked, but a matter can go active without them |
| Detect | Find the checkpoint fields (checkbox, date or picklist) and their fill rates on active matters. Retrieve validation rules and look for one that blocks advancing to the active stage when any is blank. Check whether existing gates use `ISCHANGED()`: gates without it fire on every save and tend to get switched off after user complaints |
| Recommendation | Add one gate rule per checkpoint (or one combined rule) that fires only when the stage changes into the gated value, guarded with `ISCHANGED()`. Optionally create a task per checkpoint at matter creation so users have a checklist before the gate fires |

## 5. Damages kept as flat fields on Matter

| Part | Detail |
| --- | --- |
| Symptom | Special damages, general damages or medical bill totals are typed into currency fields on the matter. No breakdown by type or provider; numbers drift from the source documents |
| Detect | Describe `advpm__Matter__c` for currency or number fields with damages, bills or specials in the label that are not roll-up summaries. Look for a damages child object; if one exists, check whether its totals roll up or are re-keyed by hand |
| Recommendation | Use a damages child object with one record per item (type, provider, amount, dates) and roll the totals up to the matter. This supports demand preparation and portfolio reporting by case type |

## 6. Offers and demands not tracked as records

| Part | Detail |
| --- | --- |
| Symptom | Demands and offers live in notes, tasks or emails. The firm cannot report days from demand to settlement or offer-to-demand ratios by carrier or adjuster |
| Detect | Check whether `advpm__Offer_And_Demand__c` (or a firm-built equivalent) exists and holds records: `SELECT COUNT() FROM advpm__Offer_And_Demand__c`. If it does, look for matter-level fields such as highest demand, latest offer and their gap |
| Recommendation | Record every demand and offer as a record on the matter, extend the managed object with your own fields where needed, and roll the key figures up to the matter. Show the history on the record page in date order |

## 7. Default package record page in use

| Part | Detail |
| --- | --- |
| Symptom | Every user sees the same matter page with every field and related list, whatever their role or the practice area |
| Detect | `SELECT DeveloperName, MasterLabel, LastModifiedDate FROM FlexiPage WHERE EntityDefinitionId = 'advpm__Matter__c'` (Tooling API). Check which page is assigned by app, record type and profile, and whether it is the package default, unchanged since install |
| Recommendation | Build role- and record-type-specific Lightning pages using dynamic forms and component visibility rules (for example, different tabs for attorneys, case managers and intake staff). Show the fields each role needs at each stage |

## 8. Key participants buried in the junction

| Part | Detail |
| --- | --- |
| Symptom | To see the responsible attorney or the defendant, users open the participants related list; reports by attorney or party need a junction report |
| Detect | Confirm `advpm__Participant__c` records with roles exist, then describe `advpm__Matter__c` for lookups such as primary attorney, referring attorney or defendant. None, or present but mostly empty, is the finding |
| Recommendation | Add matter lookups for the three to five roles people filter and report on most, kept in sync from the participant records by a record-triggered flow on `advpm__Participant__c` (formula fields cannot read child records). Keep the participant as the single source |

## 9. No roll-ups on financial children

| Part | Detail |
| --- | --- |
| Symptom | Total case value, billed to date, costs or damages are not visible on the matter, or roll-up fields show 0 on matters that clearly have child records |
| Detect | List financial children of the matter (time, expenses, damages, payments) and the roll-up fields on `advpm__Matter__c`. Compare a roll-up value against `SELECT SUM(<amount>) FROM <child> WHERE <matter lookup> = '<Id>'` for a few matters |
| Recommendation | Use native roll-up summaries where the child is master-detail to the matter, and a declarative roll-up tool or flow for lookup children. When totals read 0, check the roll-up's filter criteria, the running user's access and whether the roll-up was ever recalculated |

## 10. Intake facts not captured as structured fields

| Part | Detail |
| --- | --- |
| Symptom | Incident date, limitations deadline, insurance and policy details, signed-document dates and referral or marketing source live in notes or spreadsheets |
| Detect | Describe the matter and intake objects for fields covering: incident date, statute of limitations date and governing state, liability position, insurance carrier, policy limit and coverage confirmation, signed medical authorization date, signed fee agreement date, referral source and marketing lead source (as separate picklists). Absent, free-text, or under about 30 percent filled on open matters counts as missing |
| Recommendation | Add the missing fields with proper types, make the critical ones required by record type at the right stage, capture them at intake (form, screen flow or site), and calculate the limitations date by flow from the incident date and jurisdiction, with the result reviewed by an attorney |

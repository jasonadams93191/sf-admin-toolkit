# Flow traps

| Trap | What happens | Rule |
|---|---|---|
| Flow deployed with status Active to production | Lands inactive; a screen flow behind a quick action hides the button with no error | Deploy as Draft, confirm it is not `InvalidDraft`, then activate with a `FlowDefinition` deploy (`activeVersionNumber`); query `FlowDefinitionView.ActiveVersionId` for each flow before calling it live |
| Activating via Tooling API PATCH on `FlowDefinition` | Reports success; the flow stays inactive | Activate through a Metadata API `FlowDefinition` deploy |
| A brand-new flow shipped together with its `FlowDefinition` | Validate fails ("Invalid version number") because the definition names a version that does not exist yet | Ship the new flow in one deploy and its `FlowDefinition` in the next |
| `InvalidDraft` | Metadata API says only "has errors"; validate passes. Redeploying a never-active draft replaces the flow Id, so open Flow Builder tabs break | Query `Flow.Status` after every flow deploy; on `InvalidDraft`, read the Flow Builder errors panel for the new Id before changing anything |
| Boolean screen input defaulted from a record field, or with `isRequired` false | Saves as `InvalidDraft` | Set `isRequired` true and default from a variable |
| A Percent field placed directly as a record field on a screen | `InvalidDraft`; a check-only validate passes it | Use a number input plus an assignment |
| `BLANKVALUE` on a picklist in a flow formula | `InvalidDraft` | Wrap picklists in `TEXT()` |
| Percent values | Stored as a decimal in field formulas but raw in flow formulas: 100x errors | Divide in exactly one place; test with a worked example |
| A picklist value a record type lacks | Deploys fine; fails at runtime on that record type | Check every literal the flow writes against the live describe for each record type |
| `$Record.RecordType.DeveloperName` in a before-save formula | Costs one SOQL query per save | Test a stored field or status instead |
| A Get Records that can return nothing, read later as `{!getX.Field__c}` | Screen or formula crashes at runtime with no fault path; validate passes | Store results in variables via output assignments with `assignNullValuesIfNoRecordsFound` true; read the variables |
| Two elements with the same developer name in different decisions | Validate fails: names are unique across the whole flow | Prefix rule names with the decision name; check uniqueness before writing |
| Compound Address fields or their `__s` parts in Get Records, assignments or text templates | Validate fails "field null__NotFound doesn't exist" | Keep compound Address fields out of flows; read them in Apex |
| `triggerOrder` placed inside `<start>` | Validate fails | `triggerOrder` is a top-level Flow element |
| Screen `validationRule` on a radio button or picklist choice field | Validate fails | Put screen validation on text or text area inputs only |
| Path with more than 5 key fields on a step | Validate fails | At most 5 key fields per Path step |
| Custom Error message over 255 characters once merge fields expand | Validate fails "data value too large" | Measure the expanded length; keep under 255 |
| Flow screen Data Table with `isRequired` true | A blank selection blocks Next even with `minRowSelection` 0 | Set `isRequired` false; validate the combined selection in the action |
| Record-triggered update flow whose entry criteria test a state without "only when a record is updated to meet the condition" | Runs on every save while the state holds; a create step makes a new child on each edit | Set `doesRequireRecordChangedToMeetCriteria` on any entry that creates records or sends alerts; count children per parent before any backfill |
| Before-save assignment that stamps a date while a state holds (`Stage = X AND Date IS NULL`) | Any save stamps it, including bulk loads of records that never reached the event | Gate stamps on `ISCHANGED` of the state field (or prior-record Id is null for create) |
| A batch run with flows on for one purpose | The before-save flow also writes other fields on every touched record | List every assignment the flow makes, not only the loaded fields; bypass unless the flow effect is the point |
| A child loaded with flows bypassed whose after-save flow creates a related record | The related record is never created | List which loaded objects need their flow; run a no-op bulk update with flows on afterwards if needed |
| Email alert whose only recipient is a user lookup the triggering change just cleared | "0 recipients" fails the whole save (`CANNOT_EXECUTE_FLOW_TRIGGER`) | Add a not-null check on the recipient field before the alert, and a fault connector on every action |
| A blank lookup passed to an invocable Apex action | Arrives as `''`, not null; an Id-typed input throws "Invalid id" | Declare the invocable input as String and convert |
| Tests asserting new flow logic | Pass while the version is Draft, fail after activation (or the reverse) | Gate assertions on the active version (`FlowDefinitionView`, `FlowVersionView`) |
| Editing a flow whose active version is older than the latest | Metadata API retrieve returns the latest (often obsolete) version, so you ship logic that is not running | Compare `ActiveVersionId` and `LatestVersionId`; rebuild from the active version's Tooling `Flow.Metadata` |
| Flow rebuilt from Tooling `Flow.Metadata` JSON | JSON emits every property of the current API, including ones newer than the target `apiVersion` | Emit only properties a Metadata API retrieve at the target version carries; drop null and false defaults |
| Flow retrieved at a newer API version than `sourceApiVersion` | Source deploy rejects newer properties | Strip properties the target version rejects (when defaults), or convert with `sf project convert source --api-version <n>` and deploy with `--metadata-dir` |
| Rich-text email body styled with HTML attributes | Sanitizer strips `bgcolor`, `width`, `align`, `cellpadding` | Put styling in inline `style`; send one test email and look at it |
| A FlowDefinition-only validate JSON | The first `"id"` field is the definition Id, not the deploy Id | Read the deploy Id from `result.id` |
| Logic moved from a record-triggered flow to Apex | Flows run in system context; formula functions differ (`ADDMONTHS` keeps month ends, `Date.addMonths` does not; `DATEVALUE` of a datetime is the GMT day) | Write an equivalence table (context, bypasses, each function, order of execution) with one test per row |

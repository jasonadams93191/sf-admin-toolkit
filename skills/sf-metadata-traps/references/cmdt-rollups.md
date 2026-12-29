# Custom metadata, custom settings and roll-up tools

| Trap | What happens | Rule |
|---|---|---|
| Deploying a folder path (`customMetadata/`) | Sends every record in the folder | Name each record explicitly in the manifest |
| CMDT records in the same package as the Apex tests that read them | Tests may or may not see them, depending on how they are read | Give the class a test seam, or deploy records first; validate to confirm behaviour |
| CMDT queried as a non-admin | Returns nothing without access | Verify as the real consuming user; grant CMDT access in a permission set |
| CMDT and `COUNT(Id)` | Not supported | Use `COUNT()` |
| Managed CMDT field names | Namespaced (`ns__Field__c`) | Build field lists from `sf sobject describe` |
| CMDT description over 255 characters | Deploy fails | Keep at 255 or fewer |
| Hierarchy custom setting used as a bypass | The right design for bypasses, but a leftover row disables automation | Use a dedicated loader row; delete or reset it after the load and verify |
| A managed package's protected custom setting | Listed in `EntityDefinition`, but describe returns NOT_FOUND | Read it on the package's setup page; never promise an API read |
| Roll-up tool (such as DLRS) realtime rules | Do not recalculate when the rule changes | Run the recalculate job after any rule change or backfill; compare with source sums |
| Backfilling a roll-up result field | Overwritten on the next child change | Check which roll-up rules write a field before backfilling it; fix children instead |
| Roll-up rule on a new child object | Nothing rolls up until the tool's trigger exists on the child | Deploy the trigger and its test, then recalculate every parent |

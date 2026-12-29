# Silent-failure catalog

Operations that report success and do nothing, do something else, or fail later. Each row: the trap, then what to do. Assert against the org after acting; never trust a green result alone.

## Permissions and access

| Trap | Do this |
|---|---|
| Metadata deploys grant no field-level security, not even to the deploying admin | Grant FLS on a permission set, assign it, verify by explicit field list |
| PermissionSet, PermissionSetGroup, Profile and CustomObject deploy as full replacements; omitted lines are removed and validate passes | Retrieve the full file first, edit only the needed lines, diff, compare permission row counts before and after |
| A permission-set-only retrieve can return fewer rows than the org holds (for example objects with View All Fields) | Before deploying a set, compare org `FieldPermissions` / `ObjectPermissions` / `SetupEntityAccess` counts with the file; stop if the org has more |
| A grant inserted as data (a `FieldPermissions` or `SetupEntityAccess` record) lives only in the org | Put the same grant in the source file in the same session, or the next full-file deploy removes it |
| Permission set group recalculation is asynchronous | Poll `PermissionSetGroup.Status` until `Updated` before testing or writing data that depends on the grant |
| Inserting `FieldPermissions` on a member set fails while a group containing it is recalculating | Insert one row, wait for `Updated`, insert the next; retry, never skip |
| `FieldPermissions` has no `CreatedDate`; a date filter returns zero rows with no error | Filter by explicit field list |
| Required and master-detail fields have no `FieldPermissions` rows | Exclude them before reporting a gap; check object permissions instead |
| Person Account `__pc` fields are permissioned on Contact as `__c` | Map before diffing |
| Testing as System Administrator hides missing Apex class access and tab visibility | Check `SetupEntityAccess` for every controller and `PermissionSetTabSetting` for every tab; run one check as a non-admin |
| Integration users, site guests, Automated Process and muted groups are users too | List every user a code path runs as; prove each with `System.runAs` or a live event read back |
| "Manage Reports in Public Folders" or View All Data sees every public folder | List holders before claiming a folder is restricted |
| A Profile retrieved alone holds only permissions for components in the same retrieve | Never commit or redeploy a lone-profile retrieve |
| Anonymous Apex compiles against the running user's FLS | If a deploy stripped admin FLS, scripts stop compiling; re-grant first |
| SOQL on a custom metadata type can fail for non-admin running users | Grant the type on the running user's set; prefer `getAll()` / `getInstance()` |
| A user-lookup email alert fails the transaction when the user is blank or inactive | Guard the action with a decision on the lookup being set and active |

## Flows

| Trap | Do this |
|---|---|
| Production deploys flow versions inactive | Activate via Metadata API `FlowDefinition` (`activeVersionNumber`); read `FlowDefinitionView.ActiveVersionId` |
| Tooling PATCH on `FlowDefinition` reports success and changes nothing | Use the Metadata API type |
| A flow can deploy green as `InvalidDraft`; validate-only does not show it | Query Tooling `Flow.Status` for the new version after deploy |
| A Flow retrieve returns the latest version, not the active one; deploying a Draft over a Draft overwrites it | Read Active and Latest from `FlowDefinitionView` before and after |
| `FlowDefinitionView.IsActive` means the latest version is active | Key every check on `ActiveVersionId` |
| A formula or decision comparing a picklist to a non-existent value deploys, activates and never matches | Check every literal against the live picklist describe |
| A flow writing a picklist value the record type does not offer fails at runtime | Check value assignments per record type before activating |
| Check-only validates run tests against the old active flow version | Validate an mdapi package that includes the `FlowDefinition` so tests see the new version active |
| A screen flow deployed with the subflow it depends on activating in the same deploy can save as `InvalidDraft` | Activate the subflow first |
| Deleting flows: only inactive versions with no paused interviews; each version named (`Flow_Name-1`, `-2`) | Deactivate in one deploy, delete in a second, read each version back |
| Percent values are decimals in field formulas but whole numbers in flow formulas | A figure off by exactly 100x is this |
| Flow custom error messages are capped at 255 characters after merge fields expand | Keep the text well under the cap |

## Deploy mechanics

| Trap | Do this |
|---|---|
| `--tests Class.method` on a deploy runs 0 tests and reports green | Class names only; check `numberTestsTotal > 0` |
| A `RunSpecifiedTests` deploy needs 75% coverage on **each** class and trigger in the package from the named tests | Map each deployed class to its covering test |
| Destructive deploys are atomic; "4 succeeded, 3 failed" deleted nothing | Never assume partial success; never collapse destructive waves |
| A later deploy invalidates a validation, including someone else's | Quick deploy straight after validating; otherwise redeploy with the same tests |
| A CLI cancel result is not org state | Read `DeployRequest.Status` before launching a replacement |
| A folder path sends every file in it | Name files explicitly |
| Code Analyzer passes names the compiler rejects (class names over 40 characters, reserved words as identifiers) | Lint names and identifiers before validating |
| A new field read with `WITH USER_MODE` in the same package as the code fails "No such column" in tests | Deploy fields and FLS first, code second |
| Custom metadata records deployed in a package are not visible to tests in that same deploy | Deploy records first, or give the class a test seam |
| A custom metadata record whose file omits a value the org holds blanks it on deploy (for example a secret set in Setup) | Keep such records out of deploys (`.forceignore`); compare a fresh retrieve first |
| A RecordType retrieved on its own has no picklist value assignments; deploying it wipes them | Retrieve record types with their object |
| Omitting `platformActionList` on a layout means "keep existing" | Include it when you intend to change actions |
| A wildcard `Layout` retrieve skips managed-package layouts | Retrieve them by name |
| Custom fields on Task and Event live on `Activity` | Retrieve `Activity.X__c`, not `Task.X__c` |
| An LWC retrieve does not bring its Apex controller | Retrieve both |
| A FlexiPage visibility rule can sit on an ancestor component (tab, tabset, facet) | Read rules on the component and every ancestor |
| A Console app rejects a new tab with no `workspaceConfig` mapping | Add the mapping with the tab |
| App Builder saves and settings-record edits create no `DeployRequest` row | Also read `lastModifiedDate` from `sf org list metadata` |
| Raising an Apex class's API version can change DML behaviour | Keep the retrieved version unless you test both |

## Data and scripts

| Trap | Do this |
|---|---|
| Anonymous Apex that throws after its DML rolls back, but the JSON still shows earlier debug lines | Run with `--json`, check `result.success`, re-query |
| `sf --json` reports failure in stdout JSON; stderr can be empty | Read `status` and `result`; treat any non-zero status as failure |
| CLI JSON result shapes change between versions | Read the exact shape from a one-row dry run before the real run |
| SOQL cannot filter, group or sort on long text areas; Apex using it fails only at compile in the org | Filter on Id, a short text field or a date |
| Task and Event cannot be the inner select of a semi-join | Query parents with an aggregate instead |
| An assert message that can be null throws in a passing test | Prefix a literal: `'error: ' + value` |
| Bulk Tooling `SELECT Body FROM ApexClass` can truncate silently | Query by `Name IN (...)` and compare returned names with the list |
| Soft-deleted `*_del__c` fields are invisible to both APIs and block object deletion | Purge them in Setup first |
| A report created through the REST API defaults to "My records" and the current interval | Set scope and dates explicitly; verify by running the report |
| A new validation rule or blocking automation affects every test that writes that object | Include all those tests in the activation validate |

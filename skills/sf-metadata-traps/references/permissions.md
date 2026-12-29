# Permissions, FLS and visibility

| Trap | What happens | Rule |
|---|---|---|
| A one-field PermissionSet, PermissionSetGroup, Profile or CustomObject file | Deploy replaces the whole component; users lose access | Never deploy a partial file; overlay changes onto a full retrieve |
| Retrieved PermissionSet used as a whole-file base | Rows the org holds are missing: required fields are never retrieved, only enabled field permissions come back, and View All Fields suppresses per-field rows | Compare the file's grants with org counts (`FieldPermissions`, `ObjectPermissions`) before deploying |
| Metadata deploys grant no FLS | New fields invisible | Ship field permissions explicitly; verify by `FieldPermissions` query with an explicit field list |
| Object access on a master-detail child to a set that cannot read the master | Validate fails "Permission Read <Child> depends on Read <Master>" | Read `ObjectPermissions` for the master first; add Read on the master in the same file |
| Assigning a new permission set to every active user | Access reaches people nobody reviewed | Assign to named users after the access list is reviewed |
| `WITH SECURITY_ENFORCED` over a field few users can read | The whole query throws; a catch that returns null hides it | Read optional fields in system mode plus `Security.stripInaccessible(AccessType.READABLE, ...)` and `isSet()` |
| A new field seeded by a data load | Bulk job "Field name not found" for the loader | Give the loading user FLS in the same deploy; describe the field as that user first |
| `FieldPermissions` has no `CreatedDate` | A date filter returns 0 silently | Use explicit field lists; `SystemModstamp` on assignments |
| `FieldDefinition` hides fields with no FLS for the running user | Field looks missing | Confirm with a Tooling `CustomField` query |
| Granting on a permission set group directly | Insert fails; retrieving the group as `PermissionSet:<name>` returns nothing | Query `PermissionSet.Type`; grant on a member set; group recalculation is async — poll `PermissionSetGroup.Status` until `Updated` |
| A query right after a deploy that granted FLS through a group member | "No such column" while groups recalculate | Poll group status before running scripts |
| Permission field names on `PermissionSet` | Abbreviated and inconsistent; one wrong name fails the query | Build field lists from `sf sobject describe -s PermissionSet` |
| Apex class access only on the admin profile | LWC or lookups using the controller fail silently for users | Grant class access for every controller to the real users' sets; check `SetupEntityAccess` |
| Testing as admin | Hides missing class access, tab visibility and FLS | Confirm with one real non-admin; `UserRecordAccess` for record-level checks |
| New custom tab on no permission set | Invisible to non-admins | Add `tabSettings` per tab |
| Records owned by a load user on an object with Public Read Only OWD | Users can read but not edit migrated records | Compare OWD (`EntityDefinition.InternalSharingModel`) before loads; reassign owners or change OWD; prove with `UserRecordAccess.HasEditAccess` |
| Platform-licence users | Cannot hold some permissions (Set Audit Fields); behave differently under USER_MODE | Run loads as a full-licence user; build test users like real users |
| Licensed permission set `<license>` element | "License doesn't exist" | Use `PermissionSetLicense.DeveloperName`, not the label |
| Integration-licence users | Standard-object permissions need the licensed set; Account read depends on Contact read; person fields take FLS from Contact; address subfields are granted on the compound field | Separate licensed and unlicensed sets; include Contact |
| Named Credential callout run by an API-only integration user | "We couldn't access the credential(s)" even with the principal granted | Use a Platform or full licence for the callout user; prove with one callout as a full-licence user first |
| External Credential custom header formula | Fails when text sits outside the merge braces | Put the whole formula inside the braces (`{!'Bearer ' & $Credential...}`) |
| Async job enqueued by a platform event trigger | Runs as Automated Process or the subscriber config user | Grant callout access to the user `AsyncApexJob.CreatedBy` shows |
| Platform Cache partition in an org with no namespace | Deploy fails when purchased capacity is set | Use `allocatedCapacity` only; treat a null `get()` as a miss and recompute |
| SOQL filter on a long text or rich text field | Compile error; analyzers do not flag it | Pair the field with a checkbox flag and filter on that |
| Guest user permission sets removed | Site actions show "Authorization Required" | Check `SetupAuditTrail` for unassignments on the guest user |
| Assigning a managed package seat to read its settings | Can still get Insufficient Privileges | Ask the package admin; do not assign seats speculatively |

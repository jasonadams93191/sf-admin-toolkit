# Access queries

Replace names in angle brackets. Run each one alone first; field names vary by API version, so check `sf sobject describe --sobject PermissionSet` when one fails.

Two facts that explain most odd results:

- Every profile has a hidden permission set (`IsOwnedByProfile = true`). Read `Profile.Name` for its real name.
- A permission set group is also a permission set row, holding the group's combined grants. Read `PermissionSetGroup.DeveloperName` for its real name.

## What one user holds

```sql
SELECT PermissionSet.Name, PermissionSet.IsOwnedByProfile, PermissionSet.Profile.Name,
       PermissionSetGroup.DeveloperName, ExpirationDate
FROM PermissionSetAssignment WHERE AssigneeId = '<005 Id>'
```

To compare two users, run it for each and compare the lists. The difference is usually the answer.

## User state

```sql
SELECT IsActive, Profile.Name, Profile.UserLicense.Name, UserRole.Name FROM User WHERE Id = '<005 Id>'
SELECT IsFrozen, IsPasswordLocked FROM UserLogin WHERE UserId = '<005 Id>'
```

## Which source gives this user an object or field

```sql
SELECT Parent.Name, Parent.Profile.Name, PermissionsRead, PermissionsCreate, PermissionsEdit,
       PermissionsDelete, PermissionsViewAllRecords, PermissionsModifyAllRecords
FROM ObjectPermissions
WHERE SobjectType = '<Object>'
  AND ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = '<005 Id>')

SELECT Parent.Name, Parent.Profile.Name, PermissionsRead, PermissionsEdit
FROM FieldPermissions
WHERE SobjectType = '<Object>' AND Field = '<Object>.<Field__c>'
  AND ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = '<005 Id>')
```

No row means no grant. Exceptions: required and master-detail fields never have `FieldPermissions` rows, and an object's View All Fields permission can stand in for them.

## Who can edit a field

```sql
SELECT Parent.Name, Parent.Label, Parent.Profile.Name, Parent.PermissionSetGroup.DeveloperName
FROM FieldPermissions
WHERE SobjectType = '<Object>' AND Field = '<Object>.<Field__c>' AND PermissionsEdit = true
```

Then count active holders of those parents:

```sql
SELECT PermissionSetId, COUNT(Id) FROM PermissionSetAssignment
WHERE Assignee.IsActive = true AND PermissionSetId IN ('<0PS Id>', '<0PS Id>')
GROUP BY PermissionSetId
```

## Record access

```sql
SELECT RecordId, HasReadAccess, HasEditAccess, MaxAccessLevel
FROM UserRecordAccess WHERE UserId = '<005 Id>' AND RecordId = '<record Id>'
```

Up to 200 record Ids per query. It says whether, not why, and it ignores restriction rules, so a `true` can still be blocked. For why, use the Sharing Hierarchy action on the record, or the object's share table (`AccountShare`, `My_Object__Share`) and its `RowCause`.

## Powerful permissions

One permission per query keeps the result readable:

```sql
SELECT Assignee.Username, PermissionSet.Name, PermissionSet.Profile.Name, PermissionSetGroup.DeveloperName
FROM PermissionSetAssignment
WHERE Assignee.IsActive = true AND PermissionSet.PermissionsModifyAllData = true
```

Repeat with `PermissionsViewAllData`, `PermissionsManageUsers`, `PermissionsAuthorApex`, `PermissionsCustomizeApplication`. One person can appear several times; count distinct users.

## Unused sets

```sql
SELECT Name, Label, LastModifiedDate FROM PermissionSet
WHERE IsOwnedByProfile = false AND NamespacePrefix = null
  AND Id NOT IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE Assignee.IsActive = true)
```

A set used only inside a group shows up here, because users are assigned the group. Remove those before reporting:

```sql
SELECT PermissionSet.Name, PermissionSetGroup.DeveloperName FROM PermissionSetGroupComponent
```

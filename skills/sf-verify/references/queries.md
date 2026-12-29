# sf-verify queries

Placeholders: `<alias>`, `My_Object__c`, `My_Perm_Set`, `My_Flow`, `MyController`. Tooling queries need `--use-tooling-api` (CLI) or the Tooling option of `run_soql_query` (MCP).

## field_exists (Tooling)

```sql
-- DeveloperName has no __c suffix and no namespace prefix.
-- TableEnumOrId: API name for a standard object, the 01I Id for a custom object.
SELECT Id, DeveloperName, NamespacePrefix, TableEnumOrId
FROM CustomField
WHERE DeveloperName = 'Field_One' AND TableEnumOrId = '<object name or 01I Id>'
```

Custom object Id:

```sql
SELECT Id, DeveloperName FROM CustomObject WHERE DeveloperName = 'My_Object'
```

Secondary (hides fields without FLS for the running user):

```sql
SELECT QualifiedApiName, DurableId FROM FieldDefinition
WHERE EntityDefinition.QualifiedApiName = 'My_Object__c' AND QualifiedApiName = 'Field_One__c'
```

`FieldDefinition` and `EntityDefinition` reject `OR`; run one condition per query.

## fls_set

```sql
SELECT Parent.Name, Parent.IsOwnedByProfile, Parent.Profile.Name, Field, PermissionsRead, PermissionsEdit
FROM FieldPermissions
WHERE ParentId IN ('<0PS Id>', '<0PS Id>')
  AND Field IN ('My_Object__c.Field_One__c', 'My_Object__c.Field_Two__c')
```

Per-user check:

```sql
SELECT IsAccessible, IsUpdatable FROM UserFieldAccess
WHERE DurableId = '<FieldDefinition.DurableId>.<005 UserId>'
```

## object_perms and permset_assigned

```sql
SELECT Parent.Name, SobjectType, PermissionsRead, PermissionsCreate, PermissionsEdit, PermissionsDelete
FROM ObjectPermissions WHERE Parent.Name = 'My_Perm_Set' AND SobjectType = 'My_Object__c'

SELECT PermissionSet.Name, COUNT(Id) FROM PermissionSetAssignment
WHERE PermissionSet.Name = 'My_Perm_Set' AND Assignee.IsActive = true
GROUP BY PermissionSet.Name

SELECT DeveloperName, Status FROM PermissionSetGroup WHERE DeveloperName = 'My_Group'
```

## class_access and tab_visible

```sql
SELECT Parent.Name, Parent.IsOwnedByProfile, Parent.Profile.Name, SetupEntityId
FROM SetupEntityAccess
WHERE SetupEntityType = 'ApexClass'
  AND SetupEntityId IN (SELECT Id FROM ApexClass WHERE Name IN ('MyController', 'MyOtherController'))

SELECT Parent.Name, Parent.IsOwnedByProfile, Parent.Profile.Name, Name, Visibility
FROM PermissionSetTabSetting WHERE Name IN ('My_Object__c', 'My_Tab')
```

## flow_active_version

```sql
-- data API
SELECT ApiName, IsActive, ActiveVersionId, LatestVersionId
FROM FlowDefinitionView WHERE ApiName = 'My_Flow'

-- Tooling
SELECT Id, VersionNumber, Status FROM Flow
WHERE Definition.DeveloperName = 'My_Flow' ORDER BY VersionNumber DESC
```

`FlowDefinitionView` rejects `OR`; one query per flow.

## literals_valid

```sql
SELECT EntityParticle.QualifiedApiName, Value, IsActive
FROM PicklistValueInfo
WHERE EntityParticle.EntityDefinition.QualifiedApiName = 'My_Object__c'
  AND EntityParticle.QualifiedApiName IN ('Status__c', 'Stage__c')
```

Record type literals:

```sql
SELECT DeveloperName, IsActive FROM RecordType WHERE SobjectType = 'My_Object__c'
```

Validation rule formulas (Tooling, one row at a time):

```sql
SELECT Id, ValidationName FROM ValidationRule WHERE EntityDefinition.QualifiedApiName = 'My_Object__c'
SELECT Metadata FROM ValidationRule WHERE Id = '<03d Id>'
```

## owd_correct (Tooling)

```sql
SELECT QualifiedApiName, InternalSharingModel, ExternalSharingModel
FROM EntityDefinition WHERE QualifiedApiName = 'My_Object__c'
```

## Regression and drift

```sql
-- Was the test already failing?
SELECT ApexClass.Name, MethodName, Outcome, Message, AsyncApexJobId, SystemModstamp
FROM ApexTestResult WHERE ApexClass.Name = 'MyServiceTest' ORDER BY SystemModstamp DESC LIMIT 20

-- Recent deploys (Tooling)
SELECT Id, Status, CheckOnly, CreatedBy.Name, CompletedDate FROM DeployRequest ORDER BY CreatedDate DESC LIMIT 20

-- Recent Setup changes
SELECT Action, Section, CreatedBy.Name, CreatedDate, Display FROM SetupAuditTrail ORDER BY CreatedDate DESC LIMIT 50
```

```bash
# App Builder saves leave no DeployRequest; read metadata dates instead
sf org list metadata --metadata-type FlexiPage --target-org <alias> --json

# Blank-branch sweep after a field stops being blank
grep -rn "Field_One__c" force-app/main/default/flows | grep -E "IsNull|IsBlank|<stringValue></stringValue>"
grep -rnE "(ISBLANK|ISNULL|BLANKVALUE|NULLVALUE)\([^)]*Field_One__c" force-app/main/default/objects
grep -rnE "Field_One__c\s*(==|!=)\s*null" force-app/main/default/classes force-app/main/default/triggers

# Repo vs org
sf project retrieve start --manifest manifest/package.xml --target-org <alias>
git diff -w --stat HEAD
```

## Full test suite (as a test run, not a deploy flag)

```bash
sf apex run test --test-level RunLocalTests --code-coverage --target-org <alias> --json
sf apex get test --test-run-id <707 Id> --code-coverage --target-org <alias> --json
```

Read outcomes from the test results, and coverage from rows written after the run started.

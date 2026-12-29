# sf-deploy recipes

Commands and templates referenced from `SKILL.md`. Replace `<alias>`, `My_Object__c` and other placeholders before running; never hand a command with unresolved placeholders to someone else.

## Session start queries

```bash
# Recent deploys and validations on the target (Tooling)
sf data query --use-tooling-api --target-org <alias> --json \
  --query "SELECT Id, Status, CheckOnly, CreatedBy.Name, CreatedDate, CompletedDate FROM DeployRequest ORDER BY CreatedDate DESC LIMIT 20"

# Pending async jobs that could block a deploy of their classes
sf data query --target-org <alias> --json \
  --query "SELECT Id, ApexClass.Name, Status, JobType FROM AsyncApexJob WHERE Status IN ('Queued','Processing','Holding','Preparing')"
sf data query --target-org <alias> --json \
  --query "SELECT Id, CronJobDetail.Name, State, NextFireTime FROM CronTrigger WHERE State NOT IN ('DELETED','COMPLETE')"
```

## Finding callers and tests

```bash
# Id of the shared component
sf data query --use-tooling-api --target-org <alias> --json \
  --query "SELECT Id FROM ApexClass WHERE Name = 'MyService'"

# What depends on it (filter by Id; name filters are not supported; max 2,000 rows)
sf data query --use-tooling-api --target-org <alias> --json \
  --query "SELECT MetadataComponentName, MetadataComponentType FROM MetadataComponentDependency WHERE RefMetadataComponentId = '<Id>'"

# Tests that reference it in source
grep -rl "MyService" force-app/main/default/classes --include="*Test*.cls"
```

## Permission count check (before deploying a permission file)

1. Retrieve the full set from the target org into a scratch folder.
2. Edit a copy; change only the intended lines.
3. Compare entries by tag. Every entry in the retrieve must still be in the file you deploy, unless the change list names its removal.

```python
# permcount.py <retrieved.xml> <to-deploy.xml>
# exit 0: nothing removed; 1: an entry removed or changed (review); 2: unreadable or empty base
import sys, collections, xml.etree.ElementTree as ET

def canon(el):
    tag = el.tag.split('}')[-1]
    kids = sorted(canon(c) for c in el)
    return f'<{tag}>' + (''.join(kids) if kids else (el.text or '').strip()) + f'</{tag}>'

def load(path):
    try:
        root = ET.parse(path).getroot()
    except Exception as exc:
        print(f'UNREADABLE {path}: {exc}'); sys.exit(2)
    out = collections.defaultdict(collections.Counter)
    for child in root:
        out[child.tag.split('}')[-1]][canon(child)] += 1
    return out

base, new = load(sys.argv[1]), load(sys.argv[2])
if not any(base.values()):
    print('base file has no entries'); sys.exit(2)
status = 0
for tag in sorted(base):
    b, n = base[tag], new.get(tag, collections.Counter())
    print(f'{tag}: {sum(b.values())} -> {sum(n.values())}')
    for missing in (b - n):
        print('  removed or changed:', missing[:160]); status = 1
sys.exit(status)
```

4. Also compare org row counts with the file, because a set-only retrieve can omit rows:

```bash
sf data query --target-org <alias> --json \
  --query "SELECT COUNT() FROM FieldPermissions WHERE Parent.Name = 'My_Perm_Set'"
sf data query --target-org <alias> --json \
  --query "SELECT COUNT() FROM ObjectPermissions WHERE Parent.Name = 'My_Perm_Set'"
sf data query --target-org <alias> --json \
  --query "SELECT COUNT() FROM SetupEntityAccess WHERE Parent.Name = 'My_Perm_Set'"
```

Run the same counts after the deploy. Any drop the change list does not name: stop, report it, and propose a rollback deploy of the retrieved file (which itself needs the production confirmation).

## Validate and quick deploy

```bash
sf project deploy validate --target-org <alias> \
  --source-dir <file> --source-dir <file> \
  --test-level RunSpecifiedTests --tests MyServiceTest --tests MyCallerTest \
  --async --json

sf project deploy report --job-id <validateId> --target-org <alias> --json
# Check: status Succeeded, numberTestsTotal > 0, per-class coverage >= 75%

# Immediately before quick deploy: anything newer than the validation?
sf data query --use-tooling-api --target-org <alias> --json \
  --query "SELECT Id, CheckOnly, Status FROM DeployRequest WHERE CreatedDate > <validation CreatedDate as UTC yyyy-MM-ddTHH:mm:ssZ> AND Id != '<validateId>' AND Status NOT IN ('Failed','Canceled')"

sf project deploy quick --job-id <validateId> --target-org <alias> --json
sf project deploy report --job-id <deployId> --target-org <alias> --json
```

A validation with no Apex (only permission sets, layouts, custom metadata) is often refused for quick deploy. Run `deploy start` with the same flags instead.

## Flow activation

```bash
# Before and after
sf data query --target-org <alias> \
  --query "SELECT ApiName, ActiveVersionId, LatestVersionId, IsActive FROM FlowDefinitionView WHERE ApiName = 'My_Flow'"

# Version status (catch InvalidDraft)
sf data query --use-tooling-api --target-org <alias> \
  --query "SELECT Id, VersionNumber, Status FROM Flow WHERE Definition.DeveloperName = 'My_Flow' ORDER BY VersionNumber DESC LIMIT 2"
```

`flowDefinitions/My_Flow.flowDefinition-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<FlowDefinition xmlns="http://soap.sforce.com/2006/04/metadata">
    <activeVersionNumber>3</activeVersionNumber>
</FlowDefinition>
```

Validate with the flow active:

```bash
sf project convert source --source-dir force-app/main/default/flows/My_Flow.flow-meta.xml --output-dir mdapi_out
# add flowDefinitions/My_Flow.flowDefinition to mdapi_out and
# <types><members>My_Flow</members><name>FlowDefinition</name></types> to mdapi_out/package.xml
sf project deploy validate --metadata-dir mdapi_out --target-org <alias> \
  --test-level RunSpecifiedTests --tests MyFlowTest --json
```

`FlowDefinitionView` rejects `OR` in `WHERE`: one query per flow.

## Visibility chain queries

```bash
# 2. FLS - explicit field list (no date filters: FieldPermissions has no CreatedDate)
sf data query --target-org <alias> \
  --query "SELECT Parent.Name, Field, PermissionsRead, PermissionsEdit FROM FieldPermissions WHERE SobjectType = 'My_Object__c' AND Field IN ('My_Object__c.Field_One__c','My_Object__c.Field_Two__c')"

# 2b. Group recalculated
sf data query --target-org <alias> \
  --query "SELECT DeveloperName, Status FROM PermissionSetGroup WHERE DeveloperName = 'My_Group'"

# 3. Assigned to active users
sf data query --target-org <alias> \
  --query "SELECT PermissionSet.Name, COUNT(Id) FROM PermissionSetAssignment WHERE PermissionSet.Name = 'My_Perm_Set' AND Assignee.IsActive = true GROUP BY PermissionSet.Name"

# 4/5. Layout content and assignment (managed layouts by name)
sf project retrieve start --metadata "Layout:My_Object__c-My Object Layout" --target-org <alias>

# 6. Class access - the full controller list; compare row count with list length
sf data query --target-org <alias> \
  --query "SELECT Parent.Name, SetupEntityId FROM SetupEntityAccess WHERE SetupEntityType = 'ApexClass' AND SetupEntityId IN (SELECT Id FROM ApexClass WHERE Name IN ('MyController','MyOtherController'))"

# 7. Tab visibility
sf data query --target-org <alias> \
  --query "SELECT Parent.Name, Name, Visibility FROM PermissionSetTabSetting WHERE Name IN ('My_Object__c')"
```

## Manifest template

```
Deployment - <alias> (<PRODUCTION|SANDBOX type>) - <YYYY-MM-DD hh:mm TZ> - <change>
Validate ID : 0Af... (<n> tests: <classes>; coverage per class: ...)
Deploy ID   : 0Af...   Method: quick deploy | deploy start (reason)   Status: Succeeded (read hh:mm)
Confirmation: typed "<alias>" by <person> at hh:mm | n/a (sandbox)
Commit      : <hash>   Branch: <branch>
Callers/tests: <shared components -> test classes> | n/a
Permission files: <set> counts before -> after | n/a

DEPLOYED
  CustomField    My_Object__c.Field_One__c
  PermissionSet  My_Perm_Set
  Flow           My_Flow   active v3, latest v3, not InvalidDraft

VISIBILITY CHAIN
  OK  FLS          2/2 fields on My_Perm_Set (explicit list)
  OK  Group        My_Group Updated
  OK  Assigned     My_Perm_Set -> 4 active users
  OK  Layout       2/2 fields on "My Object Layout"
  OK  Assignment   layout -> <profiles> x <record types>
  OK  Class access 3/3 controllers
  OK  Tab          My_Object__c visible on My_Perm_Set; non-admin check as <test user role>

WHERE TO FIND IT IN THE UI
  My Object record -> Details section -> Field One, Field Two

VERIFY: <sf-verify report path | owed: what and why>
MANUAL STEPS STILL REQUIRED: none | <step>
```

## Report to the requester

```
Deploy SUCCEEDED | FAILED - <alias> (<type>)
Components : N deployed, M failed
Tests      : N run, M failed, X% coverage
Validate ID: 0Af...   Deploy ID: 0Af...   Status read at hh:mm
Flows      : n/a | My_Flow active v3 (FlowDefinitionView)
Failures   : <component> - <error>
```

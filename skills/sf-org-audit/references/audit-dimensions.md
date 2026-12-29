# Audit dimensions

One section per dimension: what to run, what bad looks like, and a finding template. Queries marked **(T)** use the Tooling API (`run_soql_query` with the Tooling option, or `sf data query --use-tooling-api`). Replace `<Object>` with API names. Some objects return only what the running user can see; audit as a System Administrator and note it in the methodology. Field and object names can vary by API version; if a query fails, record the error and mark the check `Unassessed`.

## 1. Security and identity

Run:

```sql
SELECT Score FROM SecurityHealthCheck                                    -- (T)
SELECT RiskType, Setting, OrgValue, StandardValue FROM SecurityHealthCheckRisks WHERE RiskType = 'HIGH_RISK'  -- (T)
SELECT COUNT() FROM PermissionSetAssignment
  WHERE Assignee.IsActive = true AND PermissionSet.PermissionsModifyAllData = true
SELECT COUNT() FROM PermissionSetAssignment
  WHERE Assignee.IsActive = true AND PermissionSet.PermissionsViewAllData = true
SELECT Id, Name FROM Profile WHERE UserType = 'Guest'
SELECT SobjectType, PermissionsCreate, PermissionsEdit, PermissionsDelete
  FROM ObjectPermissions WHERE Parent.Profile.UserType = 'Guest'
SELECT AppName, COUNT(Id) FROM OauthToken GROUP BY AppName
```

Also retrieve `Settings:Security` and profile login IP ranges and session settings.

Bad: Health Check score under 80, or any high-risk item; more than a handful of active users with Modify All Data or View All Data; guest users with create, edit or delete on internal objects; connected apps with "All users may self-authorize" and broad scopes; MFA not enforced for direct logins.

Template: `[N] active users hold Modify All Data` / Critical if the users are not administrators / Evidence: the assignment count query / Fix: move admin rights to a named permission set assigned to admins only.

## 2. Sharing and record access

Run:

```sql
SELECT QualifiedApiName, InternalSharingModel, ExternalSharingModel
  FROM EntityDefinition WHERE QualifiedApiName IN ('Account','Contact','Opportunity','Case','<Object>')
SELECT COUNT() FROM UserRole
SELECT COUNT() FROM Group WHERE Type = 'Regular'
```

Retrieve `SharingRules` for key objects.

Bad: Public Read/Write on objects that hold sensitive or financial data; Private with no sharing rules where teams share work (users route around it); external sharing model wider than internal need; sharing rules pointing at roles or groups that no longer have members; role hierarchy far deeper than the reporting structure.

Template: `<Object> internal OWD is Public Read/Write` / High (Critical with regulated data) / Evidence: EntityDefinition query / Fix: move to Private or Read Only with criteria-based sharing; plan the change because it affects every user.

## 3. Data model

Run:

```sql
SELECT COUNT() FROM CustomObject WHERE NamespacePrefix = null               -- (T)
SELECT DeveloperName, InlineHelpText, Description FROM CustomField
  WHERE TableEnumOrId = '<Object or custom object Id>' AND NamespacePrefix = null  -- (T)
SELECT SobjectType, DeveloperName, IsActive FROM RecordType
```

For custom objects, `TableEnumOrId` is the object Id; for standard objects it is the API name. `FieldDefinition` hides fields the running user cannot read, so prefer `CustomField` for counts.

Bad: an object near its custom field limit; most fields with no help text or description; labels such as "Old", "Do not use", "Legacy", "Test" still on layouts; several record types sharing one layout with no difference; active record types with no records.

Template: `[N] of [M] custom fields on <Object> have no help text` / Medium / Evidence: CustomField query / Fix: document or retire fields, starting with those on page layouts.

## 4. Data quality (live)

Fill rate for each field, over a fixed window:

```sql
SELECT COUNT() FROM <Object> WHERE CreatedDate = LAST_N_DAYS:730
SELECT COUNT() FROM <Object> WHERE CreatedDate = LAST_N_DAYS:730 AND <Field__c> != null
```

Rate = second count / first. Record the sample size beside every rate. Long and rich text fields cannot be filtered; mark them `Unassessed`. A window with zero records is `Unassessed`, not 0 percent. Bands: above 90 good, 50 to 90 watch, below 50 poor, below 10 abandoned.

Other checks:

```sql
SELECT SobjectType, DeveloperName, IsActive FROM DuplicateRule
SELECT COUNT() FROM Contact WHERE AccountId = null
SELECT COUNT() FROM Opportunity WHERE IsClosed = false AND CloseDate < LAST_N_DAYS:90
SELECT COUNT() FROM Case WHERE IsClosed = false AND LastModifiedDate < LAST_N_DAYS:180
```

Duplicate checks: count groups only (`GROUP BY Name HAVING COUNT(Id) > 1`, then count the rows returned). Never copy names into the report.

Bad: required-by-process fields below 50 percent; no active duplicate rules on Account, Contact or Lead; many open records past their close date.

## 5. Automation

Run:

```sql
SELECT ApiName, ProcessType, TriggerType, TriggerObjectOrEventLabel, IsActive FROM FlowDefinitionView
SELECT COUNT() FROM FlowDefinitionView WHERE ProcessType = 'Workflow' AND IsActive = true
SELECT Name, TableEnumOrId FROM WorkflowRule                               -- (T)
SELECT TableEnumOrId, COUNT(Id) FROM ApexTrigger
  WHERE Status = 'Active' GROUP BY TableEnumOrId HAVING COUNT(Id) > 1         -- (T)
```

Retrieve active flows and read them for fault paths, hard-coded Ids, DML or queries inside loops, and entry conditions that fire on every save.

Bad: active Process Builder processes or workflow rules (Salesforce ended support for both at the end of 2025; migrate to flows); several record-triggered flows plus triggers on one object with no documented order (use flow trigger order); flows with no fault path on DML or callouts; inactive flow versions piling up.

Template: `[N] Process Builder processes still active` / High / Evidence: FlowDefinitionView count / Fix: migrate to record-triggered flows, one object at a time, with tests.

## 6. Apex and LWC code

Run:

```sql
SELECT PercentCovered FROM ApexOrgWideCoverage                              -- (T)
SELECT ApexClassOrTrigger.Name, NumLinesCovered, NumLinesUncovered
  FROM ApexCodeCoverageAggregate                                             -- (T)
SELECT Name, ApiVersion FROM ApexClass WHERE NamespacePrefix = null ORDER BY ApiVersion
```

Coverage data is only as fresh as the last test run; state its age, or mark it `Unassessed`. Run `run_code_analyzer` (or `sf code-analyzer run`) over retrieved source and count findings by severity and rule. Search source for hard-coded record Ids (15 or 18 character literals) and review matches by hand.

Bad: org coverage near 75 percent; classes with zero coverage; `without sharing` with no reason; SOQL or DML in loops; triggers with logic in the body and no handler; classes on very old API versions.

Template: `Code Analyzer reports [N] severity 1-2 findings across [M] classes` / High / Evidence: analyzer run summary / Fix: fix by rule, starting with security rules.

## 7. Validation rules

```sql
SELECT EntityDefinition.QualifiedApiName, ValidationName, Active FROM ValidationRule   -- (T)
```

Retrieve formulas for key objects.

Bad: none on objects that drive reports or integrations; rules that fire on every save when they should use `ISCHANGED`; hard-coded profile names or user Ids as bypasses; error messages that do not tell the user what to fix.

## 8. Limits and storage (live)

`sf org list limits --target-org <alias>` (or the REST `/limits` resource). Record `DataStorageMB`, `FileStorageMB`, `DailyApiRequests` and `DailyAsyncApexExecutions` as used and maximum.

Bad: storage above 80 percent; daily API use regularly above 70 percent; an object close to its custom field limit.

## 9. User experience

```sql
SELECT COUNT() FROM Report WHERE LastRunDate = null OR LastRunDate < LAST_N_DAYS:365
SELECT COUNT() FROM Dashboard WHERE LastViewedDate < LAST_N_DAYS:180
SELECT COUNT() FROM Dashboard WHERE RunningUser.IsActive = false
SELECT SobjectType, COUNT(Id) FROM ListView GROUP BY SobjectType
SELECT DeveloperName, Type FROM FlexiPage                                    -- (T)
```

Bad: dashboards running as inactive users; large numbers of unused reports; dozens of overlapping list views on one object; key objects still on the default record page.

## 10. Users and licences (live)

```sql
SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense
SELECT MasterLabel, TotalLicenses, UsedLicenses FROM PermissionSetLicense
SELECT COUNT() FROM User WHERE IsActive = true AND (LastLoginDate = null OR LastLoginDate < LAST_N_DAYS:90)
SELECT COUNT() FROM UserLogin WHERE IsFrozen = true
```

Bad: active users who have not logged in for 90 days (cost and attack surface); integration users on full admin profiles; shared logins.

## 11. Integrations and packages

`sf package installed list --target-org <alias>`, then for each namespace count records in one of its main objects to tell in-use from installed-but-unused.

```sql
SELECT NamespacePrefix, Status, AllowedLicenses, UsedLicenses, ExpirationDate FROM PackageLicense
SELECT DeveloperName, Endpoint FROM NamedCredential
SELECT SiteName, EndpointUrl, IsActive FROM RemoteProxy                      -- (T)
```

Bad: expired or unused packages; credentials stored in custom settings or code instead of named credentials; active remote sites for endpoints nobody owns.

## 12. Technical debt and release readiness

```sql
SELECT COUNT() FROM AuraDefinitionBundle WHERE NamespacePrefix = null        -- (T)
SELECT COUNT() FROM ApexPage WHERE NamespacePrefix = null
```

Plus: classes, triggers and components on API versions that are retired or near retirement; inactive flows and draft versions; unused custom permissions; fields and objects with deprecation markers in their labels.

Template: `[N] Apex classes on API version below <threshold>` / Medium / Evidence: ApexClass query / Fix: raise versions in batches with full test runs.

## Finding template fields

Every finding fills: ID, dimension, title (with the number), severity, theme, evidence (query and result), recommendation, effort, impact. See `../assets/findings-schema.json`.

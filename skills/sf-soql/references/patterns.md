# SOQL patterns

## Joins

| Need | Pattern |
|---|---|
| Field from a parent | `SELECT Name, Account.Industry FROM Contact` |
| Field from a custom parent | `SELECT Name, My_Parent__r.Name FROM My_Child__c` (`__c` becomes `__r`) |
| Children of each parent | `SELECT Name, (SELECT Id FROM Contacts) FROM Account` (child relationship name from the describe) |
| Parents that have a child | `WHERE Id IN (SELECT AccountId FROM Contact)` |
| Parents with no child | `WHERE Id NOT IN (SELECT AccountId FROM Contact WHERE AccountId != null)` |
| Owner that may be a queue | `SELECT Owner.Name, Owner.Type FROM Case` |
| Lookup to several objects | `SELECT TYPEOF What WHEN Account THEN Industry ELSE Name END FROM Event` |

Limits: 55 child-to-parent relationships, 20 parent-to-child subqueries, 5 levels up. Going more than one level down needs API 58.0 or later, and Bulk API does not support it.

## Counting and grouping

```sql
-- by month
SELECT CALENDAR_YEAR(CreatedDate) y, CALENDAR_MONTH(CreatedDate) m, COUNT(Id) total
FROM Case GROUP BY CALENDAR_YEAR(CreatedDate), CALENDAR_MONTH(CreatedDate)

-- possible duplicates
SELECT Email, COUNT(Id) FROM Contact WHERE Email != null
GROUP BY Email HAVING COUNT(Id) > 1

-- stale open records
SELECT OwnerId, COUNT(Id) FROM Case
WHERE IsClosed = false AND LastModifiedDate < LAST_N_DAYS:30 GROUP BY OwnerId
```

`LastModifiedDate < LAST_N_DAYS:30` means "older than 30 days". `= LAST_N_DAYS:30` means "within the last 30 days".

## Setup questions

Setup data has its own objects. Some need the Tooling API (`--use-tooling-api`).

| Question | Object |
|---|---|
| Who logged in, and did it fail? | `LoginHistory` |
| Who changed this setting? | `SetupAuditTrail` |
| Which flows are active? | `FlowDefinitionView` |
| Which fields exist? | `CustomField` (Tooling) |
| Which validation rules are on? | `ValidationRule` (Tooling) |
| Which jobs are scheduled? | `CronTrigger`, `CronJobDetail` |

Access questions: sf-access-audit. "What uses this field": sf-impact-check.

## Error messages

| Message | Usual cause |
|---|---|
| `No such column` | Typo, missing `__c`, or the running user has no field access |
| `Didn't understand relationship` | Used `__c` where `__r` belongs, or the wrong child relationship name |
| `sObject type is not supported` | No object access, a Tooling-only object, or a typo |
| `field can not be filtered` | Long text, rich text or encrypted field in `WHERE` |
| `must be grouped or aggregated` | A selected field is missing from `GROUP BY` |
| `Too many query rows` (Apex) | More than 50,000 rows in one transaction; filter or use Batch Apex |
| `Non-selective query` (Apex trigger) | Large object with no indexed filter |
| `Implementation restriction` | The object needs a specific filter; read the message, it names it |

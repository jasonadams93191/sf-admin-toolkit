---
name: sf-impact-check
description: Find what depends on a Salesforce field, object, picklist value, flow or class before it is changed, renamed or deleted, and give a go or no-go. Use for "can I delete this field", "what uses this", "where is this used", "what breaks if I change", "is this field safe to remove", "rename this picklist value".
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# Impact check

Answer "what breaks if I change this?" before anyone changes it. Read only: this skill ends with a decision, and sf-deploy makes the change.

No single source finds everything. Use all four and say which ones you ran.

## 1. Pin down the change

Write one line: component API name, org, and exactly what changes (delete, rename the label, rename the API name, change type, make required, retire a value). A label rename is low risk. An API name, type or value change is not.

## 2. Search four places

| # | Source | Finds | Misses |
|---|---|---|---|
| 1 | "Where is this used?" on the field in Setup, or `MetadataComponentDependency` | Layouts, flows, formulas, classes, Lightning pages | Reports, text references, picklist values |
| 2 | Text search of freshly retrieved source | Picklist values, dynamic Apex, email merge fields, names in strings | Anything not retrieved |
| 3 | The data | Whether anyone uses it | Why they use it |
| 4 | People and outside systems | Integrations, exports, spreadsheets, BI tools | - |

**Source 1**, Tooling API:

```sql
SELECT MetadataComponentName, MetadataComponentType
FROM MetadataComponentDependency WHERE RefMetadataComponentId = '<18-character Id>'
```

Get the Id from Tooling `CustomField` (`DeveloperName` has no `__c`). Salesforce labels this object beta: at most 2,000 rows, no `COUNT()`, `ORDER BY` or `LIKE`, and no filter on component names. It leaves out reports; those need Bulk API 2.0. An empty result is a clue, never proof.

**Source 2**: retrieve flows, objects, layouts, Lightning pages, permission sets, email templates, reports, classes, triggers and components, then:

```bash
grep -rlw "My_Field__c" force-app | sort
```

For a picklist value, search the literal in quotes and in XML. Reports come down only by named folder, so list the folders you covered.

**Source 3**: counts only.

```sql
SELECT COUNT() FROM My_Object__c WHERE My_Field__c != null
SELECT MAX(LastModifiedDate) FROM My_Object__c WHERE My_Field__c != null
```

The second is when those records last changed, not when the field did. Long text fields cannot be filtered; say "not measured".

**Source 4**: ask who owns each integration on the object. Look at the integration users' field access as a hint.

## 3. Rate each hit

| Rating | Meaning |
|---|---|
| Blocks | Salesforce refuses the change until this is removed |
| Breaks | The change goes through, then this fails or gives wrong results |
| Cosmetic | A gap on a page or an empty report column |
| Dead | An inactive flow version or unused report. Confirm, then ignore |

Silent breaks to look for by hand: a filter or branch on a retired picklist value that never matches again, a report filter that drops the field, a roll-up that stops updating, an integration writing to a field that is gone.

## 4. Decide

```text
Change   : delete My_Object__c.Old_Status__c in <alias>
Decision : GO | GO AFTER FIXES | NO-GO
Used by  : 2 blocks, 1 breaks, 3 cosmetic
Data     : 1,204 of 58,000 records filled

| Rating | Type | Component | What to do first |

Searched : <the four sources, with folders covered>
Not searched: <what is missing, so the owner knows the risk>
Undo     : <how to put it back, and what cannot be put back>
```

GO needs all four sources done. If one was skipped, the best answer is GO AFTER FIXES with that check listed.

**Prefer to retire before deleting.** Take the field off layouts, remove edit access, add "Retired <date>" to the description, wait a full business cycle (month end, quarter end), then delete. Back up the values first. A deleted custom field can be restored for 15 days, but not as it was: required and unique settings, field dependencies and master-detail relationships have to be rebuilt, and layouts edited since then need it added back. Deletes stop for confirmation in every org (sf-deploy).

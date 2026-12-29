# CaseCloud managed object catalog

A map of the CaseCloud managed package by domain. Treat every name here as a starting point: package versions add, rename and retire objects, and many listed fields are summaries rather than a full list. Confirm with an `EntityDefinition` query and a describe of the target org before you cite or build on anything.

| Item | Value |
| --- | --- |
| Vendor | AdvoLogix, part of Mitratech |
| Matter Management namespace | `advpm__` |
| Spend Management namespace | `advspm__` |
| Hub object | `advpm__Matter__c` |
| Party junction | `advpm__Participant__c` |

Relationship shorthand: MD = master-detail (child is deleted with the parent, parent controls sharing), lookup = optional reference.

## 1. Core matter

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Matter__c` | The hub. One record per legal matter or case | Lookups to Account (client), Contact (primary contact), court, parent matter (self-lookup), default rate. Fields include matter number, status, stage, practice area, matter type, open and close dates, description. Can hold several hundred fields: never `FIELDS(ALL)` |
| `advpm__Matter_Team__c` | Users on a matter with a role (responsible attorney, billing attorney and so on) | MD to Matter; lookup to User; role picklist |
| `advpm__Matter_Note__c` | Notes on a matter | MD to Matter |
| `advpm__Matter_History__c` | Change history for a matter | MD to Matter |

## 2. Participants and roles

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Participant__c` | Junction for every person or organization involved in a matter: client, opposing counsel, defendant, witness, expert, judge, insurer | MD to Matter; lookups to Account, Contact, User; role field |
| `advpm__Participant_Role__c` | Available participant roles and their settings | Reference data |
| `advpm__Party__c` | Party records some package features derive from participants | Confirm presence and use in the org |

## 3. Time and expense

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Time__c` | Time entries | MD to Matter; lookups to timekeeper and UTBMS code; hours, rate, amount, date, narrative, status (draft through billed) |
| `advpm__Expense__c` | Expense entries | MD to Matter; lookup to UTBMS expense code; amount, date, description, status |
| `advpm__Timekeeper__c` | A person who records time | Lookups to User and Contact; default rate, timekeeper number, title |

## 4. Billing, payments and trust

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Billing__c` | Invoice built from time and expenses | MD to Matter; billing date, total, due date, status |
| `advpm__Billing_Line__c` | Invoice line | MD to Billing; lookup to a time or expense entry |
| `advpm__Payment__c` | Payment against a billing | Lookups to Billing and Matter |
| `advpm__Trust__c` | Trust or retainer account for a matter | MD to Matter; balance, status |
| `advpm__Trust_Transaction__c` | Trust deposit or withdrawal | MD to Trust |

## 5. Fee arrangements (template to instance)

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Fee_Arrangement_Template__c` | Reusable fee structure: hourly, flat, contingency, blended | Type, description |
| `advpm__Fee_Arrangement__c` | A template applied to one matter | MD to Matter; lookup to template; type, effective and expiration dates |
| `advpm__Fee_Arrangement_Rate__c` | Rate overrides inside an arrangement | MD to Fee Arrangement; lookup to Timekeeper |

## 6. Budgets

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Budget2__c` | Current budget object | MD to Matter; budget, actual, remaining, status |
| `advpm__Budget__c` | Deprecated; do not build on it | — |
| `advpm__Budget_Line__c` | Phase or task budget line | MD to Budget2; lookup to UTBMS code |

## 7. Activity plans (template to instance)

Activity plans apply a templated set of tasks to a matter, often by stage or practice area. Object API names in this area differ between package versions; some orgs show `advpm__ActionPlanTemplate__c` and `advpm__APTTaskTemplate__c` rather than the names below. Query `EntityDefinition` for `%Plan%` and `%Template%` before citing any of them.

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Activity_Plan_Template__c` | Reusable plan definition | Parent of task templates |
| `advpm__Activity_Template__c` | Task definition inside a plan template | MD to plan template |
| `advpm__Activity_Plan__c` | A plan applied to a matter | MD to Matter; lookup to template |
| `advpm__Activity__c` | One task in an applied plan | MD to plan; status, due date, assignee, description, sequence |
| `advpm__Activity_Dependency__c` | Predecessor and successor link between activities | Two lookups to Activity |

## 8. Intake and conflicts

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Intake__c` | New-matter request | Lookups to Account and Contact; status (pending, approved, rejected), requested by, practice area, description |
| `advpm__Intake_Form__c` | Configurable intake form definition | Reference data |
| `advpm__Conflict_Check__c` | One conflict search | Lookup to Matter or Intake; status (pending, clear, conflict found), run date |
| `advpm__Conflict_Result__c` | One hit from a conflict search | MD to Conflict Check; entity name, match type, resolution |

A firm may run its own unmanaged intake object in place of the managed one. Check which object the firm's flows, pages and integrations write to.

## 9. Legal holds

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Legal_Hold__c` | Preservation notice | Lookup to Matter; status (active, released), hold and release dates |
| `advpm__Legal_Hold_Custodian__c` | Person under a hold | MD to Legal Hold; lookup to Contact or User; acknowledgment status and date |

## 10. Classification codes

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__UTBMS_Code__c` | UTBMS task, activity and expense codes | Code, code type, phase, description |
| `advpm__SALI_Code__c` | SALI standard matter classification | Code, category, description |

## 11. Documents

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Document__c` | Pointer to a file held in an external document system | MD to Matter; document type, source (iManage, SharePoint, NetDocuments, Google Drive), external Id, URL |

Files may instead live in Salesforce Files or in a third-party storage package. Trace where a firm's files really land before making claims about them.

## 12. Court, calendar and requests

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Court_Entity__c` | Court, tribunal or jurisdiction reference | Name, jurisdiction, court type, address |
| `advpm__Date_Calculation__c` | Rules-based deadline calculation (CalendarRules) | Lookup to Matter; trigger date, calculated date, rule |
| `advpm__Medical_Record__c` | Tracks medical records requests, not clinical content | Confirm fields in the org |
| `advpm__Offer_And_Demand__c` | Settlement offers and demands on a matter | Confirm fields in the org |

## 13. Resources

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advpm__Resource__c` | Personnel tracking beyond the User record | Lookup to User; department, title, rate, availability |

## 14. Spend Management (`advspm__`)

| Object | Role | Key relationships and fields |
| --- | --- | --- |
| `advspm__Invoice__c` | Outside counsel invoice, LEDES capable | Lookups to Matter and vendor Account; invoice number, total, status |
| `advspm__Invoice_Line__c` | Invoice line | MD to Invoice; UTBMS code, amount |
| `advspm__Rate_Card__c` | Agreed vendor rates | Lookup to vendor Account |
| `advspm__Billing_Guideline__c` | Outside counsel billing guidelines | Parent of guideline rules |
| `advspm__Guideline_Rule__c` | One rule in a guideline | MD to Billing Guideline |

## 15. Configuration

| Object | Role |
| --- | --- |
| `advpm__AdvoLogix_Setting__c` | Package-wide settings (custom setting) |
| `advpm__Object_Mapping__c` | Mapping configuration used by integrations |
| `advpm__Automation_Rule__c` | Package automation rule definitions |

Configure these through the AdvoLogix Setup tab (see the help site), not by editing records directly, unless the documentation says to.

## Patterns

Hub and spoke around the matter:

```text
Account <- advpm__Matter__c -> Contact
              |
              +-- Participant (junction, with role)
              +-- Matter Team (users, with role)
              +-- Time, Expense
              +-- Billing -> Billing Line
              +-- Trust -> Trust Transaction
              +-- Fee Arrangement (from template)
              +-- Budget2 -> Budget Line
              +-- Activity Plan (from template) -> Activity
              +-- Legal Hold -> Custodian
              +-- Conflict Check -> Conflict Result
              +-- Document
```

Template to instance: fee arrangements and activity plans both copy a reusable template onto a matter.

Common three-level master-detail chains: Matter to Billing to Billing Line; Matter to Activity Plan to Activity; Matter to Budget2 to Budget Line; Matter to Trust to Trust Transaction; Matter to Legal Hold to Custodian.

Master-detail children inherit the matter's sharing and support native roll-up summaries to it; lookup children need a flow, Apex or a roll-up tool for totals.

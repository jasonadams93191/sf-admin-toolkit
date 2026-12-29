---
name: sf-casecloud
description: Reference for CaseCloud, the AdvoLogix (now Mitratech) legal matter management managed package on Salesforce. Use for any question or build on a CaseCloud org — matters, participants and roles, activity plans, intake and conflicts, time, billing, trust, fee arrangements, budgets, spend management — and whenever you see the advpm__ or advspm__ namespace, AdvoLogix, or help.advologix.com. Covers the data model, help-site lookup, integrations into CaseCloud orgs and common CaseCloud org anti-patterns.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# CaseCloud reference

## What CaseCloud is

CaseCloud is a Salesforce-native legal practice and matter management product sold by AdvoLogix, now part of Mitratech. It ships as a managed package:

| Namespace | Module |
| --- | --- |
| `advpm__` | Matter Management: matters, participants, activity plans, intake, conflicts, time, expenses, billing, trust, fee arrangements, budgets, legal holds, court and calendar |
| `advspm__` | Spend Management: outside counsel invoices, rate cards, billing guidelines |

Everything a firm adds on top (fields, objects, flows, pages) lives outside those namespaces and can differ in every org.

## Core rules

| Rule | Detail |
| --- | --- |
| Use API names | Write `advpm__Matter__c`, `advpm__Participant__c`, never just the label. Labels are renamed per firm; API names are not |
| Never edit managed components | Do not change, delete or try to deploy over anything in `advpm__` or `advspm__`. Extend with your own fields, objects, flows and Lightning pages, and keep your additions unprefixed (or in your own namespace) |
| Matter is the hub | `advpm__Matter__c` is the center of the model; nearly every other object looks up or rolls up to it. It is also the pipeline: do not design Opportunities for matter intake or tracking |
| Participant is the party model | `advpm__Participant__c` is the junction that links Accounts, Contacts and Users to a Matter with a role (client, opposing counsel, defendant, witness, expert, judge and so on). Key party automation on the Participant, not on a Matter lookup |
| Describe the live org | The catalog in `references/data-model.md` gives shape, not truth. Get field types, picklist values, required flags and relationships from a describe of the target org. Package versions and firm customizations both change what is there |
| No `FIELDS(ALL)` on Matter | `advpm__Matter__c` can carry several hundred fields. Name the fields you need, or describe first and pick |
| Check licenses before designing | Many firms put staff on Salesforce Platform licenses, which have no Lead or Opportunity access. Run the license query (Integrations below) before any Lead-based intake, conversion or marketing design |
| Expect Person Accounts | Individual clients are commonly Person Accounts. Confirm, and put upsert keys and client lookups on Account |
| Managed intake vs firm intake | The package has `advpm__Intake__c` and `advpm__Intake_Form__c`, but a firm may run its own unmanaged intake object instead. Confirm which one the firm's flows and pages actually use |
| Read-only first | Follow sf-guardrails for any write. Use sf-design before building, sf-metadata-traps before deploying |

**Litify is a different product.** Litify uses the `litify_pm__` namespace and has no public documentation. Do not apply this skill's object names or help-site links to it; describe the live org instead.

## Question routing

| Question shape | Go to |
| --- | --- |
| Which object, field or relationship; building automation, reports or LWCs on CaseCloud objects | Data model: `references/data-model.md`, then a live describe |
| How do I configure, set up or use a feature; UI walkthroughs | Help-site lookup (below) |
| Connecting a marketing, intake, call-tracking or other external system | Integrations (below) |
| Reviewing a CaseCloud org's health or build quality | `references/anti-patterns.md`, run inside sf-org-audit |
| Designing new fields, objects or automation | sf-design and sf-best-practices, with the rules above |

## Data model lookup

1. Find the domain in `references/data-model.md` (core matter, participants, time and expense, billing, fee arrangements, budgets, activity plans, intake and conflicts, legal holds, classification codes, documents, court and calendar, resources, spend management, configuration).
2. Confirm the object exists in the target org before citing it:

   ```sql
   SELECT QualifiedApiName, Label FROM EntityDefinition
   WHERE NamespacePrefix IN ('advpm','advspm') ORDER BY QualifiedApiName
   ```

3. Describe the object for fields and picklists. Answer with API names and relationship direction (lookup vs master-detail).
4. If the question is really about configuration or UI steps, switch to the help-site lookup.

## Help-site lookup

The public documentation lives at `https://help.advologix.com`. Fetch the closest section, summarize the steps, and always give the article URL.

| Area | Path | Covers |
| --- | --- | --- |
| Matter Management: Use and Learn | `/m/Use_and_Learn_MM` | Activity plans and templates, matters, participants, conflict checking, intake forms, date calculations, Matter Planner, Matter Timeline, fee arrangements, time, billings, budgets |
| Matter Management: Configuration and Automation | `/m/Configuration_Automation_MM` | AdvoLogix Setup tab, assignment rule sets, AdvoDoc, Digital Experiences |
| Matter Management: Getting Started | `/m/Getting_Started_MM` | Install and first setup |
| Spend Management | `/m/Use_and_Learn_SM`, `/m/Configuration_Automation_SM` | Invoices, guidelines, spend configuration |
| Document integrations | `/m/iManage`, `/m/SharePoint`, `/m/NetDocuments`, `/m/HotDocs`, `/m/Google_Drive_GD` | DMS and document assembly connectors |
| Other integrations | `/m/UniCourt_UC`, `/m/CT_SOP`, `/m/Accounting_Seed_AS`, `/m/CalendarRules_CR` | Court data, service of process, accounting, rules-based deadlines |

Rules:

- If the site does not cover the topic, say so plainly. Do not fill the gap from memory; fall back to the data model or a live describe.
- The site is reorganized from time to time. If a path returns 404, search the site rather than guessing a new slug.

## Integrations into CaseCloud orgs

### Check first (read-only)

| Check | Query or step | What it decides |
| --- | --- | --- |
| User licenses | `SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense WHERE Status = 'Active'` | Platform-only staff means no Lead. Spare Salesforce Integration licenses can back an API-only integration user for inbound writes |
| Person Accounts | `SELECT COUNT() FROM RecordType WHERE SobjectType = 'Account' AND IsPersonType = true` | If greater than 0, clients are likely Person Accounts; keys go on Account |
| Intake object | `SELECT QualifiedApiName FROM EntityDefinition WHERE QualifiedApiName LIKE '%Intake%'` | Which intake object the firm uses (managed or its own) |
| Existing integration fields | Describe Account and the intake object for external Ids, source-system Ids, UTM or click-Id fields, lead source | Reuse before you create |

### Rules

| Rule | Why |
| --- | --- |
| Native marketing-platform connectors often create only Leads or Contacts. The HubSpot Salesforce connector, for example, cannot create Person Accounts, and a business Contact cannot be turned into a Person Account in place | A no-Lead, Person Account org needs a custom create path |
| Use a relay with upserts: the source system's webhook goes to a small relay that upserts the Person Account on an Account external Id and upserts the intake record (with its client lookup) on an external Id holding the source system's stable event key, in one composite REST call | Both upserts make a replayed webhook update instead of duplicating. Upserting only the Account still creates a new intake record, and reruns intake automation, on every replay |
| Authenticate the relay with an External Client App (client credentials flow) running as a dedicated API-only integration user | Salesforce steers new integrations to External Client Apps rather than new Connected Apps |
| Write back to the source system from a record-triggered flow (async path) with an HTTP callout through a Named Credential and External Credential that hold the vendor token | Declarative, and the token never sits in source or in a flow |
| Writeback runs as the user whose save fired the flow. A Salesforce Integration (API-only) license cannot use an External Credential principal, so if the design needs writeback, that user needs a Platform or full license with access to the principal. Prove one webhook-triggered callout as that user before recommending the design | Otherwise the callout fails at runtime with a permissions error |
| Do not sync marketing-platform deals into the org | They create Opportunities, which CaseCloud orgs do not use for matters |
| Re-verify vendor tiers, limits and connector behavior on the vendor's own site before quoting them. For example, HubSpot workflow webhooks and custom code actions require a higher Operations or Data Hub tier, while a private-app webhook subscription works on any paid tier | Vendor packaging changes often |

## Traps

| Trap | Symptom | Rule |
| --- | --- | --- |
| Person Account record type in a permission set | Validate fails: `no RecordType named Account.PersonAccount found` | Reference it as `PersonAccount.PersonAccount` in `recordTypeVisibilities` |
| Lead-based design in a Platform-licensed org | Users cannot see or convert Leads | Run the license check before any design |
| Automation keyed on a Matter lookup for a party | Misses parties added through the Participants component | Key on `advpm__Participant__c` |
| Matter "medical record" object read as clinical data | Wrong data model assumptions | `advpm__Medical_Record__c` tracks records requests, not clinical content; confirm its fields in the org |
| Deprecated budget object | Data lands where nothing reads it | Use `advpm__Budget2__c`, not the deprecated `advpm__Budget__c`; confirm in the org |

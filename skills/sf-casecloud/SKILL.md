---
name: sf-casecloud
description: Reference for CaseCloud (AdvoLogix, now Mitratech), the legal matter management package on Salesforce. Use for any question or build on a CaseCloud org (matters, participants, intake, conflicts, billing, trust, spend), or on seeing advpm__, advspm__ or help.advologix.com.
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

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
| Check licenses before designing | Many firms put staff on Salesforce Platform licenses, which have no Lead or Opportunity access. Run the license query (`references/integrations.md`) before any Lead-based intake, conversion or marketing design |
| Expect Person Accounts | Individual clients are commonly Person Accounts. Confirm, and put upsert keys and client lookups on Account |
| Managed intake vs firm intake | The package has `advpm__Intake__c` and `advpm__Intake_Form__c`, but a firm may run its own unmanaged intake object instead. Confirm which one the firm's flows and pages actually use |
| Read-only first | Follow sf-guardrails for any write. Use sf-design before building, sf-metadata-traps before deploying |

**Litify is a different product.** Litify uses the `litify_pm__` namespace and has no public documentation. Do not apply this skill's object names or help-site links to it; describe the live org instead.

## Question routing

| Question shape | Go to |
| --- | --- |
| Which object, field or relationship; building automation, reports or LWCs on CaseCloud objects | Data model: `references/data-model.md`, then a live describe |
| How do I configure, set up or use a feature; UI walkthroughs | Help site: `references/help-site.md` |
| Connecting a marketing, intake, call-tracking or other external system | `references/integrations.md` |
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

For configuration, setup or UI steps, read `references/help-site.md` for the section paths on `https://help.advologix.com`. Always give the article URL; if the site does not cover the topic, say so rather than answering from memory.

## Integrations into CaseCloud orgs

Before connecting any external system, or designing anything Lead-based, read `references/integrations.md`: read-only checks first (licenses, Person Accounts, intake object, existing fields), then the relay, auth and writeback rules.

## Traps

| Trap | Symptom | Rule |
| --- | --- | --- |
| Person Account record type in a permission set | Validate fails: `no RecordType named Account.PersonAccount found` | Reference it as `PersonAccount.PersonAccount` in `recordTypeVisibilities` |
| Lead-based design in a Platform-licensed org | Users cannot see or convert Leads | Run the license check before any design |
| Automation keyed on a Matter lookup for a party | Misses parties added through the Participants component | Key on `advpm__Participant__c` |
| Matter "medical record" object read as clinical data | Wrong data model assumptions | `advpm__Medical_Record__c` tracks records requests, not clinical content; confirm its fields in the org |
| Deprecated budget object | Data lands where nothing reads it | Use `advpm__Budget2__c`, not the deprecated `advpm__Budget__c`; confirm in the org |

---
name: sf-test-data-seed
description: Build idempotent Apex seed scripts that fill a sandbox, scratch or developer org with realistic sample data so dashboards, reports, list views and demos populate, plus a matching cleanup script. Use for "seed the org", "populate the dashboard", "make the demo look real", "UAT seed", "demo data", "fill the empty report", or "clean up the seed data".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Test data seed

Empty dashboards make a finished build look broken. This skill produces a re-runnable Apex script that loads believable sample data, works around the org's validation rules and automation, and can be removed cleanly afterwards.

## Hard limits

| Rule | Detail |
| --- | --- |
| Never production | Seeds run only in a sandbox, scratch org or Developer Edition org. Every script starts with an org guard that aborts otherwise. If asked to seed production, refuse and suggest a sandbox |
| Synthetic only | No real names, emails, phone numbers, addresses, tax IDs or dates of birth. Use `example.com` emails and `555-01xx` phone numbers |
| Marked | Every seeded record carries a marker so it can be found and deleted without touching anything else |
| Narrow updates | Update existing records only when you can identify them as seed or demo data (marker or explicit Id list). Never update by a broad filter |

Check the target first with `list_all_orgs` (Salesforce DX MCP server) or `sf org list`, and confirm the alias. Follow `sf-guardrails` for any data write.

## When to use

- Before UAT, a demo, training or a stakeholder walkthrough
- After a sandbox refresh that wiped sample data
- When a report or dashboard is empty and needs a representative shape

Skip it for real data migrations (use a load plan with Data Loader or Bulk API) and for Apex unit test data (use `@testSetup` and a test data factory instead).

## Core principles

### 1. Idempotent by default

Running the script twice must not fail and must not double the data.

| Pattern | Use when |
| --- | --- |
| `upsert` on an external Id field | You can add a field such as `Seed_Key__c` (Text, External ID, Unique). Preferred |
| Query then insert-if-missing | No external Id field is available; match on a deterministic key such as `Name` |
| `dirty` flag on updates | Enriching existing records; only write when a value actually changes |

Use deterministic values (index-based, not `Math.random()`), so re-runs write the same data.

### 2. Marker field and naming

Recommended: one custom field per seeded object, `Seed_Key__c`, External ID and Unique, values like `SEED-ACC-001`. It doubles as the upsert key and the cleanup filter. Deploy it through `sf-deploy` first and grant it in a permission set.

If adding fields is not allowed, prefix a filterable text field (`Name`, `Subject`) with `SEED -`. Long text areas such as `Description` cannot be filtered in SOQL, so they are not usable as a marker.

### 3. Validation-rule and automation aware

Before writing the script, list what will fire:

```sql
-- Tooling API (run_soql_query with the Tooling option, or sf data query --use-tooling-api)
SELECT ValidationName, Active, EntityDefinition.QualifiedApiName
FROM ValidationRule
WHERE EntityDefinition.QualifiedApiName IN ('Account','Contact','Opportunity','Case')

SELECT Name, TableEnumOrId, Status FROM ApexTrigger
WHERE TableEnumOrId IN ('Account','Contact','Opportunity','Case')
```

Retrieve record-triggered flows with `retrieve_metadata` or `sf project retrieve start --metadata Flow`. Read each rule formula and each flow entry condition, then pick only fields and values that will not trip them. Record the findings in the script header.

If a rule must be avoided, change the data, not the rule. Never add `Test.isRunningTest()` bypasses to production code for a seed. If the org already has a bypass custom permission or custom setting, use it explicitly and document that you did.

### 4. Realistic, not random

- Dates spread across 6 to 12 months, not all today
- Stage and status mixes that look like a real pipeline (most open, some won, some lost)
- Amounts in sensible ranges for the business, clearly fictional
- Several owners if the dashboards group by owner (use existing test users; do not create licensed users casually)

### 5. Partial-success writes with reporting

Use `Database.upsert(records, field, false)` and log every failed row with its errors. End the script with counters so the runner sees inserted, updated, skipped and failed totals.

## Script structure

Every seed script has these parts, in order. See `assets/seed-skeleton.apex`.

1. Header comment: purpose, what it does, what it deliberately does not do and why, idempotency status, how to run, date
2. Org guard: abort unless sandbox, scratch or Developer Edition
3. Lookups: record type Ids, owner Ids, existing reference records; fail fast with a clear `System.debug` if any are missing
4. Parent records first (Account), then children (Contact, Opportunity, Case) referencing parents by external Id
5. Counters and a summary debug line

## Running it

| Route | Command |
| --- | --- |
| `sf` CLI | `sf apex run --file scripts/apex/seed_demo.apex --target-org <alias>` |
| Developer Console | Debug, Open Execute Anonymous Window, paste, Execute |
| Reusable class | `DemoSeed.cls` plus `DemoSeedTest.cls`, deployed via `sf-deploy`, run with `DemoSeed.run();` |

Anonymous Apex is not exposed as a tool on every MCP server version; the CLI route always works. Tool names may vary by server version.

Watch governor limits: one anonymous run allows 150 DML statements and 10,000 DML rows. Keep each object to one bulk DML call. For more than a few thousand rows, split by batch key or use a Queueable class.

## Verify

Run these after the first run and again after the second:

```sql
SELECT COUNT() FROM Account WHERE Seed_Key__c LIKE 'SEED-%'
SELECT StageName, COUNT(Id) FROM Opportunity WHERE Seed_Key__c LIKE 'SEED-%' GROUP BY StageName
```

Checklist:

- [ ] Header block present and accurate
- [ ] Org guard aborts on a production org (read the guard; do not test it on production)
- [ ] First run completes with zero failed rows, or failures are explained
- [ ] Second run completes and the counts are unchanged
- [ ] Each target dashboard, report and list view shows data
- [ ] No unexpected side effects (tasks, emails, platform events, outbound messages). Check deliverability settings before seeding: sandbox email access is often "System email only", but a scratch or Developer Edition org may send email
- [ ] Cleanup script tested in the same org
- [ ] Seed version and date noted in the repo `CLAUDE.md` (see `sf-org-context`)

## Cleanup

`assets/cleanup-seed.apex` deletes seeded records child-first (Case, Opportunity, Contact, Account) by marker only, behind the same org guard. Run it before handing the org back or before reseeding from scratch. It never deletes records without the marker.

## What not to do

- Seed production, or a full-copy sandbox that holds real customer data, without the data owner's say-so
- Copy real customer values into a seed, even "anonymised" by hand
- Update records by broad filters such as `WHERE CreatedDate = LAST_N_DAYS:30`
- Write the seed before validation rules and flows are stable; you will rewrite it
- Disable validation rules or flows to make a seed pass

## Assets

| File | Purpose |
| --- | --- |
| `assets/seed-skeleton.apex` | Full runnable skeleton: guard, lookups, Account, Contact, Opportunity, Case upserts, counters |
| `assets/idempotent-patterns.apex` | Reference patterns: upsert by external Id, query-then-insert, enrich with a dirty flag, spread dates and owners, anti-pattern |
| `assets/cleanup-seed.apex` | Marker-scoped delete, child-first |

Related skills: `sf-guardrails` (org classification and data-write rules), `sf-deploy` (marker field deploy), `sf-verify` (post-seed checks), `sf-metadata-traps`.

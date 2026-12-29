---
name: sf-best-practices
description: Salesforce design review — solution-tier check (platform native, Salesforce native, AppExchange, custom), Flow vs Apex choice, data model, security, UI and naming conventions, with a review checklist. Use for "review this design", "is this best practice", "Flow or Apex", "should this be custom", "check the build plan", "naming convention for", or when reviewing a spec, build plan or flow design.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce best practices review

Review the current deliverable (a spec, build plan, data model, flow design or a direct question) against the practices below. Give findings with a concrete alternative, not just a label. Platform mechanics (governor limits, metadata shapes, API behaviour) come from Salesforce documentation; when this file and current Salesforce docs disagree, the docs win. For trap-level detail see `sf-metadata-traps`; for code-level security and performance, `sf-security-performance-review`.

## Solution tier check

Classify every proposed item and challenge anything marked custom.

| Tier | Use when | Red flag |
|---|---|---|
| Platform native | An installed product or managed package already provides it (activity plans, document generation, approvals in the package) | Marked custom though the installed product already does it |
| Salesforce native | A standard capability handles it: flow, validation rule, formula, roll-up, report, approval process, Dynamic Forms, standard component | Marked custom though declarative tools would work |
| AppExchange | A mature, supported package covers it (e-signature, document generation, form builders, data tools) | Marked custom though a well-known package exists; note licence cost as the trade-off |
| Custom | Nothing in the tiers above meets the requirement | No written justification of why tiers 1-3 fall short |

Checklist:

1. Is any item marked custom that could be platform native or Salesforce native?
2. Are installed packages' features identified correctly for this org (read the package, do not assume)?
3. Is Apex proposed where a flow would do?
4. Does the build plan list items by tier, native first?

## Flow or Apex

| Choose Flow when | Choose Apex when |
|---|---|
| Same-record field updates (before-save flow) | Complex logic across many objects or large data volumes |
| Cross-object updates of modest volume (after-save flow) | Heavy callout orchestration, retries, parsing |
| Guided user input (screen flow) | Precise transaction or error control, partial success handling |
| Scheduled batch of modest size (scheduled flow) | Recursion control or ordering that flows cannot express |
| Admins must maintain it | Reusable services with unit tests across many entry points |

Rules either way:

- One automation entry point per object per context: one trigger per object with a handler class; consolidate record-triggered flows and set `triggerOrder`.
- Before-save flows for same-record updates; after-save for related records.
- Guard against recursion (static flags in Apex, entry conditions "only when updated to meet the criteria" in flows).
- Platform events for decoupled or async processing; scheduled flows or Batch Apex instead of time-based legacy workflow.
- Retire Process Builder and Workflow Rules; migrate to flows.
- Every flow action has a fault path; every Apex entry point handles partial failure deliberately.

## Data model

- Standard objects before custom; record types before separate objects for variants of one entity.
- Avoid field sprawl: reuse fields, group related ones, retire unused ones.
- Formula fields and roll-up summaries before code that stores derived values. Never store what can be derived at query time unless reporting or performance requires it.
- Master-detail when the child has no meaning without the parent and you need roll-ups or inherited sharing; lookup otherwise.
- Junction objects for many-to-many.
- External Id fields on anything loaded or integrated.
- Clear API names: no abbreviations, no spaces, singular object names.

## Security

- Least privilege: start closed, open as needed.
- Permission sets and permission set groups for access; profiles only for what requires them (login hours, IP ranges, page layout assignment, defaults).
- Field-level security in permission sets, checked by explicit field list.
- OWD as restrictive as the business allows; open with sharing rules, teams or groups.
- Avoid View All / Modify All, View All Data and Modify All Data except for narrowly justified admin or integration users.
- Integration users on the integration licence where possible; outbound auth through Named Credentials.
- Mark regulated or sensitive fields (PII, PHI, financial) and confirm who can read them.

## UI and UX

- Lightning App Builder and standard components before custom LWC.
- Dynamic Forms for conditional field visibility; Dynamic Actions for context-sensitive buttons.
- List views and Kanban before custom dashboards for simple work queues.
- In-App Guidance for training rather than long help text everywhere.
- Keep pages focused by role; hide what a role does not use.

## Performance

- No SOQL or DML inside loops; bulkify everything.
- Selective, indexed filters on large objects; request custom indexes for hot filters.
- Watch per-transaction limits (100 SOQL, 150 DML in synchronous Apex) including what other automation on the object consumes.
- Platform Cache for frequently read reference data.
- Flatten deep flow decision trees with subflows.

## Deployment

- Source-driven development with the `sf` CLI and version control.
- Develop and test in sandboxes or scratch orgs; validate before deploying; promote to production through `sf-deploy`.
- Explicit `package.xml` manifests; `destructiveChanges.xml` for removals.
- At least 75% coverage org-wide and per deploy; aim higher with meaningful assertions.

## Naming conventions

| Item | Convention | Example |
|---|---|---|
| Object | Singular noun, words joined by underscores | `Equipment_Request__c` |
| Field | Descriptive, no abbreviations | `Date_Of_Request__c` |
| Flow | `<Object>_<Action>_<Type>` (RTF, SF, Sched, Screen) | `Equipment_Request_Submit_RTF` |
| Apex class | PascalCase with a role suffix | `EquipmentRequestTriggerHandler`, `EquipmentRequestService`, `EquipmentRequestController` |
| Test class | `<Class>Test` (keep at 40 characters or fewer) | `EquipmentRequestServiceTest` |
| LWC | camelCase | `equipmentRequestForm` |
| Permission set | Feature plus role | `Equipment_Request_Approver` |

Apex is case-insensitive: never name a local or parameter the same as a class constant in any letter case. When a handler diffs old and new values (multi-select, lookups), load lookups for both sets so removed values are handled.

## Review checklist

When reviewing a deliverable:

1. Data model follows standard patterns; nothing duplicates an existing field or object.
2. Each automation uses the right tool (Flow vs Apex) and has one entry point per object and context.
3. No security gaps: FLS set, sharing not over-opened, no View All without reason.
4. Naming is consistent across objects, fields, flows, classes and permission sets.
5. No anti-patterns: triggers without handlers, SOQL in loops, hard-coded Ids or URLs, unguarded recursion.
6. Tier assignments hold; every custom item is justified.
7. Existing installed-package features are used before building alternatives.
8. Each finding comes with the improvement and, where possible, the Salesforce documentation reference.

Output a table: item, finding, severity (high, medium, low), recommendation. Then a one-line overall verdict.

---
name: sf-security-performance-review
description: Security and performance review of Salesforce Apex, triggers, LWC and Visualforce (including guest and Experience Cloud surfaces) — CRUD/FLS, sharing, USER_MODE and stripInaccessible, SOQL injection, guest exposure, governor limits, query shape and Lightning page-load architecture — backed by Code Analyzer and ApexGuru scans. Run on request for "security review", "check FLS/CRUD", "is this performant", "page load", "review this Apex/LWC", "production ready".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce security and performance review

Audit changed Apex, LWC and Visualforce for security and performance and return a verdict with copy-paste fixes. This skill **audits; it does not build**. It never rewrites feature logic itself; it produces findings and suggested diffs the author applies.

Run it when asked. It is not an automatic gate on every deploy, but `sf-deploy` may ask for it before production.

## Inputs

| Input | Required | Notes |
|---|---|---|
| Files | Yes | Absolute paths to the changed `.cls`, `.trigger`, `.js`, `.html`, `.page`, `.component` files. Batch large changes (about 10 per analyzer run); never sample |
| Project dir | Yes | The SFDX project root (for analyzer config discovery) |
| Diff base | If available | Branch, commit or org retrieve the change is measured against, to split introduced from pre-existing findings |
| Target org | Optional | Enables ApexGuru runtime data and live FLS checks. Classify it with `sf-guardrails` first |

With no org, run static passes only and say runtime data was unavailable.

## Tools

From the Salesforce DX MCP server (`@salesforce/mcp`); tool names may vary by server version:

| Tool | Use |
|---|---|
| `run_code_analyzer` (selector `Security,Performance`, plus `Recommended`) | Static scan of the changed files |
| `query_code_analyzer_results` | Filter the results by category and severity |
| `scan_apex_class_for_antipatterns` | ApexGuru: `Schema.getGlobalDescribe()`, unbounded SOQL, unused fields, runtime severity when an org is connected |
| `guide_lwc_best_practices`, `guide_lws_security` | LWC best-practice and Lightning Web Security guidance |
| `run_apex_test` | Confirm tests still pass after fixes |

CLI alternative: `sf code-analyzer run --rule-selector Security,Performance --target <files> --output-file results.json`. Read the JSON file and exit code, never just the console summary.

Always run the analyzer first, then reason about its findings. If it cannot run (server not loaded, tool error, no output file), the verdict is **UNKNOWN**, never PASS. If the analyzer logs a processing error for a file, that file is **NOT SCANNED** for those rules: name it and say which manual checks stood in.

## Passes

| Pass | Scope | By |
|---|---|---|
| A Static scan | Apex, triggers | Analyzer |
| B CRUD/FLS and sharing design | Apex | Read-through |
| C Governor limits and query shape | Apex | Read-through + analyzer |
| D ApexGuru antipatterns | Apex | Analyzer |
| E Page-load architecture | LWC | Read-through |
| F LWC security | LWC | Read-through + analyzer |
| G Visualforce and guest surfaces | VF, Sites, Experience Cloud | Read-through, when touched |
| H Access metadata | Permission sets, tabs | Read-through, when shipped |
| I Post-fix re-run | All | Analyzer + tests |

### A — Static scan

Expect `ApexCRUDViolation` and `ApexSharingViolations` on system-mode code; judge each in Pass B rather than auto-dismissing. Escalate: SOQL/SOSL injection, `without sharing` with no justification, hard-coded secrets or tokens, `@AuraEnabled(cacheable=true)` on a method that performs DML.

### B — CRUD, FLS and sharing

- Classes declare sharing explicitly. `with sharing` by default; `inherited sharing` for utilities; `without sharing` only with a header comment naming why system mode is needed and what bounds the query.
- User-facing reads enforce the user's access: `WITH USER_MODE` in static SOQL, `Database.query(..., AccessLevel.USER_MODE)` / `Database.queryWithBinds(..., AccessLevel.USER_MODE)` for dynamic SOQL. `WITH SECURITY_ENFORCED` is the older form; it throws on the first unreadable field and does not cover the `WHERE` clause.
- DML respects CRUD/FLS: `insert as user`, `Database.insert(records, AccessLevel.USER_MODE)`, or `Security.stripInaccessible(AccessType.CREATABLE|UPDATABLE, records)` before DML.
- Optional fields that some users cannot read: query in system mode, then `Security.stripInaccessible(AccessType.READABLE, rows)` and check `isSet()`; do not let one unreadable field fail the whole query.
- `@AuraEnabled(cacheable=true)` only on methods with no DML.
- A deliberate system-mode design (for example a controller that must show restricted figures to a specific audience, gated by permission-set access to the component) is a note, not a blocker, when it is documented in the class header and access is controlled at the permission and component level. Record it as an exception.

### C — Governor limits and query shape

Flag: SOQL or DML in loops; queries with no `WHERE` and no `LIMIT`; unbounded `MAX`/`COUNT` scans where `ORDER BY ... DESC LIMIT 1` would do; `Schema.getGlobalDescribe()` (use `Type.forName(name)` or `Schema.describeSObjects`); recursive triggers without a guard; synchronous callouts in a trigger transaction; heap-heavy loops that belong in Batch Apex or a Queueable; non-selective filters on large objects; queries on a long text field in `WHERE` (not allowed).

### D — ApexGuru

Run per class. `getGlobalDescribe` is critical; unbounded SOQL is major. Known false positive: "unused field" inside a semi-join (`WHERE Id IN (SELECT Parent__c FROM ...)`); the subquery field is the filter. Note and dismiss it.

### E — LWC page-load architecture

Apex round-trips and render churn dominate Lightning page paint time. Check, and list each as run or skipped with a reason:

- **Single-call hydration.** One wire or imperative call returning a composed DTO beats one call per section.
- **`@wire` with `cacheable=true`** for reads so Lightning Data Service caching serves repeat views.
- **Light lifecycle hooks.** No Apex calls in `renderedCallback`; keep it idempotent; keep `connectedCallback` cheap.
- **Lazy render.** Tabs and accordions render content only when active (`lwc:if`).
- **No reactive churn.** Do not rebuild large arrays in getters; decorate data once in the setter or wire handler.
- **Base components** (`lightning-record-picker`, `lightning-record-edit-form`, `lightning-datatable`) over hand-rolled ones; they enforce FLS and render efficiently.
- **Debounce** type-ahead input before calling Apex.
- No `console` statements in shipped code; no `localStorage` for state that should be reactive.
- `refreshApex` only refreshes Apex wires; UI API wires need `notifyRecordUpdateAvailable` or a refreshable Apex source.

### F — LWC security

- Client-supplied filter values are bound variables in Apex, never concatenated into SOQL. Validate sort fields and object names against an allow list.
- No secrets in JavaScript. No `lwc:dom="manual"` + `innerHTML` with unsanitised input.
- Data returned to the component matches the user's FLS unless a documented exception applies.
- External scripts and styles load from static resources; third-party hosts must be in CSP Trusted Sites. Check Lightning Web Security behaviour with `guide_lws_security`.

### G — Visualforce, Sites and guest users

Runs whenever the change touches a Visualforce page, a public Site, an Experience Cloud page, or any controller a guest can reach.

- **Reach.** List every method a guest can call (`controller`, `extensions`, `@RemoteAction`, `@AuraEnabled` in a guest-accessible component). All are in scope, not just the edited one.
- **Guest profile.** Guest users should have minimal object access; guest record access comes from guest sharing rules, not from `without sharing`.
- **`without sharing` on a guest path** needs a header justification; then the query must be bound to a token or link and filtered on expiry, with `LIMIT 1` where one record is expected. Unjustified is major.
- **Tokens.** Generated with `Crypto.generateAesKey` / `Crypto.getRandomLong` encoded with `EncodingUtil`, never a record Id or timestamp; expiring; single-use where possible. State what data the token returns. Unchecked token strength is a gap, not a pass.
- **Output encoding.** `{!HTMLENCODE()}`, `JSENCODE`, `URLENCODE` in Visualforce; no `escape="false"` on user data.
- **CSRF and redirects.** No state-changing GET; no open redirects from a `retURL` parameter.

### H — Access metadata

When the release ships permission sets, groups, profiles or tabs:

- Every Apex controller shipped (LWC, Aura, VF, invocable) has `classAccesses` in the intended permission set — all of them.
- Field permissions checked by explicit field list against the fields the code reads and writes.
- Each new tab has the intended `tabSettings`.
- When merging into an existing permission set, diff the org's current file against the new one; any removed grant is a finding.
- This pass is static. Post-deploy proof (class access, tab visibility, FLS as a real non-admin user) belongs to `sf-verify`.

### I — Post-fix re-run

After fixes, re-run the analyzer and ApexGuru on the changed files and run the relevant tests. Any edit after the review voids it for that file.

## Severity and verdict

| Severity | Definition |
|---|---|
| BLOCKER | Injection, secret exposure, SOQL/DML in a loop, unbounded production query, guest data exposure, will fail deploy; ApexGuru critical that runs per row or per page load |
| MAJOR | Works in dev but hurts production: extra round-trips, `getGlobalDescribe` once per transaction, unjustified `without sharing`, missing user-mode enforcement on user-facing reads, render churn, missing class access or tab grant |
| MINOR | Console statements, naming, micro-optimisations |

Decide the verdict on **introduced** findings; report pre-existing ones separately and never hide them.

- **PASS** — 0 blocker, 0 major
- **PASS_WITH_NOTES** — 0 blocker, 1-2 major
- **FAIL** — any blocker, or 3+ major
- **UNKNOWN** — the analyzer did not run, or a changed file is NOT SCANNED with no stand-in named. Never treat UNKNOWN as clean.

## Output

| Severity | Pass | Finding | Location | Introduced / pre-existing | Fix |
|---|---|---|---|---|---|
| MAJOR | D ApexGuru | `Schema.getGlobalDescribe()` | `MyController.cls:71` | Pre-existing | `Type.forName(apiName).newInstance()` |
| MAJOR | C | Unbounded `MAX()` scan | `MyService.cls:129` | Introduced | `ORDER BY Date__c DESC LIMIT 1` |
| NOTE | B | System mode by design | `ReportController.cls` | Pre-existing | Documented exception; access gated by permission set |
| NOT SCANNED | A | Analyzer processing error | `compA.js` | n/a | Manual Pass F stood in; re-run after analyzer fix |

The Fix column is mandatory on every row. Under the table add: the pass ledger (run, skipped with reason, or substituted tool), the analyzer output path, NOT SCANNED files, recorded exceptions, and items handed to `sf-verify`. End with one line, for example:

**VERDICT: PASS_WITH_NOTES — 0 blockers, 1 major introduced, 1 pre-existing, 1 file NOT SCANNED.**

## Calibration

A clean, well-written change should come back PASS or PASS_WITH_NOTES. A freshly generated controller with zero findings deserves a second look at query shape and round-trip count. Never report "looks good" without having run the analyzer and ApexGuru; a read-through alone is not a substitute. Verify any object or field name against the org before asserting it exists.

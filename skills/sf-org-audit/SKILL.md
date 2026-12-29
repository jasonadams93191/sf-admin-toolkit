---
name: sf-org-audit
description: Run a read-only, evidence-based health audit of a Salesforce org across security, sharing, data model, data quality, automation, code, limits, UI and technical debt, and produce a findings report with severity, the query behind each finding, and recommendations. Use for "audit this org", "org health check", "what's wrong with this org", "technical debt review", "security posture check", or before taking over an org.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce org audit

A structured, repeatable diagnostic of one org. Every finding is backed by the query or metadata file that produced it, so anyone can re-run it and get the same answer. The audit only reads; it never changes the org.

## Inputs

Confirm these before running anything. Ask once if any are missing.

| Input | Notes |
| --- | --- |
| Target org alias | From `list_all_orgs` or `sf org list`. State it in the report |
| Access | **live** (connected org), **metadata** (retrieved source on disk), or **both** (preferred) |
| Scope | All dimensions, or a named subset (for example "security only") |
| Output folder | Where findings and the report are written |
| Audience | Internal team, leadership, or an outside reviewer. Sets the tone of the summary only |

## Rules

- **Read only.** Queries, describes and retrievals. No DML, no deploys, no setting changes. Follow `sf-guardrails`.
- **Evidence or it did not happen.** Every finding cites the exact query, command or metadata path and its result. No evidence, no finding.
- **Counts, not content.** Report counts and percentages. Never put record names, field values or personal data in the report. Fill rates count populated rows; they never group by field values on data that may be sensitive.
- **Unassessed is a result.** If a check cannot run (no access, a limit, a missing permission), record it as `Unassessed` with the reason. Never drop it silently.
- **Factual tone.** State what was observed, the risk, and the fix. No superlatives.

## Tools

| Need | Salesforce DX MCP server tool | CLI alternative |
| --- | --- | --- |
| Orgs | `list_all_orgs` | `sf org list`, `sf org display` |
| Data and Tooling queries | `run_soql_query` (Tooling API option) | `sf data query [--use-tooling-api]` |
| Metadata | `retrieve_metadata` | `sf project retrieve start --manifest package.xml` |
| Code scan | `run_code_analyzer`, `scan_apex_class_for_antipatterns` | `sf code-analyzer run` |
| Limits | (none on some versions) | `sf org list limits` |
| Coverage | `run_apex_test` | `sf apex run test --code-coverage` |

Tool names may vary by server version. Running tests executes code in the org: do it only in a sandbox or with the owner's agreement, otherwise read existing coverage from `ApexCodeCoverageAggregate` and say how old it is.

## Dimensions

Full query lists, warning signs and finding templates are in `references/audit-dimensions.md`.

| # | Dimension | Needs live data? |
| --- | --- | --- |
| 1 | Security and identity (admin permissions, MFA, sessions, connected apps, guest users) | Partly |
| 2 | Sharing and record access (OWD, sharing rules, roles, public groups) | No |
| 3 | Data model (objects, fields, help text, record types, unused fields) | No |
| 4 | Data quality (fill rates, duplicates, orphans, stale records) | Yes |
| 5 | Automation (flows, Process Builder, workflow rules, triggers per object, fault paths) | No |
| 6 | Apex and LWC code (coverage, API versions, anti-patterns, hard-coded Ids) | Partly |
| 7 | Validation rules | No |
| 8 | Limits and storage (data and file storage, API usage, custom object and field limits) | Yes |
| 9 | User experience (Lightning pages, list views, reports and dashboards) | Partly |
| 10 | Users and licences (inactive users, unused licences, integration users) | Yes |
| 11 | Integrations and packages (installed packages, named credentials, remote sites) | Partly |
| 12 | Technical debt and release readiness (old API versions, retired features, drafts) | No |

With metadata only, mark dimensions 4, 8 and 10 as `Unassessed: live access required`.

## Severity

| Level | Meaning | Typical action |
| --- | --- | --- |
| Critical | Security exposure, data loss risk, compliance gap with regulated data (PII, PHI, financial), or a broken core process | Fix now |
| High | Significant risk or a workflow users route around | Plan within 30 days |
| Medium | Data hygiene or maintainability problem with a real cost | Backlog with an owner |
| Low | Cosmetic or convenience | Backlog |
| Info | Observation, no action needed | None |
| None | Check ran, nothing found | Listed in methodology |
| Unassessed | Check could not run | Listed with the reason |

## Workflow

1. **Set up.** Create `<output>/findings/`, `<output>/report/` and `<output>/audit-log.md`. Write the org alias, user, date and access mode at the top of the log.
2. **Investigate.** Work one dimension at a time. For a large org, run one subagent per dimension, each given its dimension section, the access mode and the output folder. Each writes `findings/<dimension>-<n>.json` that conforms to `assets/findings-schema.json` and appends one line per query to `audit-log.md`.
3. **Consolidate.** Read every findings file. Merge findings with one root cause (keep all evidence), group by theme, sort by severity then impact, and flag quick wins (low effort, medium or high impact). Write `findings/consolidated.json`.
4. **Review gate.** Show the user a table: ID, title, theme, severity, effort, impact. Ask them to confirm or change severities before writing the report.
5. **Report.** Fill `assets/audit-report-template.md` into `report/<org>-audit-<date>.md`. Convert to Word or PDF only if asked.
6. **Critique.** Run `sf-critic` on the report before it leaves the team.

## Themes

Use one theme per finding: Security and Access, Data Quality, Automation and Code, Platform Limits, User Experience, Technical Debt.

## Recommendations

Keep recommendations at the design level: what to change and why, with an effort band (Low under 4 hours, Medium 4 to 16 hours, High over 16 hours). Do not write the Apex or Flow in the report; that is a build task for `sf-design` and `sf-build`.

## Saving what you learn

- Facts about this org (object counts, packages, traps) go in the repo `CLAUDE.md` via `sf-org-context`, not in this skill.
- A new, generally useful check belongs in `references/audit-dimensions.md` as a skill change.

## Don't

- Change anything in the org during an audit
- Assert a finding without its query or file
- Put record names, field values or personal data in the report
- Hide checks that could not run
- Write code in the recommendations

## Files

| File | Purpose |
| --- | --- |
| `references/audit-dimensions.md` | Queries, warning signs and finding templates per dimension |
| `assets/findings-schema.json` | JSON Schema for one finding |
| `assets/audit-report-template.md` | Report structure |

Related skills: `sf-guardrails`, `sf-security-performance-review` (deeper code and page-load review), `sf-best-practices`, `sf-metadata-traps`, `sf-org-context`, `sf-critic`.

For a CaseCloud org, add the checks in sf-casecloud `references/anti-patterns.md` as an extra dimension.

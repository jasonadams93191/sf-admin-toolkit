# Salesforce org audit: <org label>

| | |
| --- | --- |
| Org | `<alias>` (<org Id>, <edition>, <sandbox / production>) |
| Audited as | <username, profile> |
| Date | <YYYY-MM-DD> |
| Access | <live / metadata / both> |
| Prepared by | <name or team> |

## 1. Summary

This audit reviewed <N> dimensions and recorded <N> findings: <N> Critical,
<N> High, <N> Medium, <N> Low. <N> checks could not be run (see section 2).

Top themes (one sentence each, from the Critical and High findings):

- <theme sentence>
- <theme sentence>
- <theme sentence>

No evidence or finding detail here; that is in section 3.

## 2. Scope and method

- Dimensions reviewed: <list>
- Data window for counts and fill rates: <for example, records created in the last 730 days>
- Tools: <Salesforce DX MCP server tools and `sf` CLI commands used>
- Checks not run, and why: <list, or "none">
- Checks run with nothing found: <list>
- Point in time: findings reflect the org on the audit date.
- Read only: nothing in the org was changed.

## 3. Findings by theme

Themes in this order: Security and Access, Data Quality, Automation and
Code, Platform Limits, User Experience, Technical Debt. Within each theme,
Critical first.

### <Theme>

#### <ID>: <Finding title>

| Severity | Effort | Impact | Dimension |
| --- | --- | --- | --- |
| <Critical / High / Medium / Low> | <Low / Medium / High> | <High / Medium / Low> | <dimension> |

**Evidence.** `<query or command>` returned <result> (sample <n>, run <time>).

**Risk.** <one or two sentences on the risk>

**Recommendation.** <design-level change; no code>

## 4. Quick wins

Low effort, Medium or High impact, ordered by impact.

| # | Finding | Effort | Impact | Suggested owner |
| --- | --- | --- | --- | --- |
| 1 | <ID: title> | Low | High | <role> |

## 5. Planned improvements

Group the High and Medium findings that need planned work into two or three
themes. For each: the underlying cause, the general approach, rough effort,
and the order to tackle it in. Keep it at design level.

## 6. Suggested roadmap

| Window | Focus | Findings |
| --- | --- | --- |
| Next 2 weeks | Quick wins and Critical items | <IDs> |
| 1 to 3 months | Planned improvements | <IDs> |
| 3 to 6 months | Structural changes (sharing model, automation consolidation) | <IDs> |

## Appendix A: Queries and commands

Every query and command run, in order, with its result count. Copy from
`audit-log.md`.

## Appendix B: Fill-rate table

| Object | Field | Populated | Sample | Rate | Band |
| --- | --- | --- | --- | --- | --- |

## Appendix C: Unassessed checks

| Check | Reason | What is needed to run it |
| --- | --- | --- |

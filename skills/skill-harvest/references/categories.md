# Categories

Give every finding and register row exactly one category. When two fit, pick the one the work is mostly about; if a row clearly spans two, split it into two rows.

| Category | Covers | Usually points to |
|---|---|---|
| Salesforce admin and build | Fields, objects, flows, layouts, permissions, deploys, data loads, reports built in the org | The matching sf-* skill (see sf-router) |
| Data and reporting | Pulling numbers, recurring reports and dashboards, reconciling counts, data cleanup outside an org | New skill or an edit to a reporting skill |
| Documents and templates | Drafting, formatting and reusing letters, forms, memos, checklists, template merges | New template skill |
| Email and communication | Recurring messages, replies, status updates, chat posts, follow-ups | New drafting skill with placeholders |
| Scheduling and meetings | Booking, prep notes, agendas, meeting summaries, follow-up tasks | New skill or a connector how-to |
| Research | Looking things up repeatedly: vendor docs, rules, release notes, how-tos | Research skill with source list and check dates |
| Spreadsheets | Recurring workbook builds, formulas, cleanup, imports and exports | New skill using the spreadsheet tools |
| Compliance and privacy | Access reviews, handling confidential material, retention, audit prep | Edit sf-guardrails for org rules; otherwise a new checklist skill |
| Personal productivity | Task lists, daily or weekly reviews, file organization, notes | Small personal skill |
| Tool and connector usage | How to use a specific tool or connector correctly, its limits and failure modes | Tool notes inside the skill that uses it, or a short tool skill |
| Skill library upkeep | Overlapping, stale, unused or badly triggered skills | Edit, merge or retire proposal |

## Kinds of finding

| Kind | Signal in the sources |
|---|---|
| Workflow | The same sequence of steps done again and again |
| Repeated question | The same "how do I" or "where is" asked more than once |
| Gotcha | Something that silently went wrong or surprised the user |
| Correction | The user told Claude (or a colleague) "no, that's wrong" and fixed it |
| Tool lesson | A tool or connector behaved in a way that had to be worked around |
| Template | A document or message rebuilt from scratch each time |

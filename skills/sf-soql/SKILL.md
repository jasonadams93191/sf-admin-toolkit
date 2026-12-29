---
name: sf-soql
description: Write, explain, fix or speed up a SOQL query from a plain-English question, checked against the real object first. Use for "write a query for", "how many records", "pull a list of", "what does this query do", "why does this query fail", "this query is slow", or to turn a report request into SOQL.
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# SOQL helper

Turn a question into a query that is correct, small and safe to run.

## Steps

1. **Restate the question** in one line, including the part people leave out: which records count, which dates, whose time zone, active only or all.
2. **Look up the names.** Describe the object and use the API names it returns. Never guess a field, relationship or picklist value; labels and API names often differ. Ask for only the fields you need, since a full describe of a large object floods the context.
3. **Count first.** Run `SELECT COUNT() FROM ... WHERE ...` before selecting rows. If the number surprises the person, the filter is wrong.
4. **Select the fewest fields.** Add `LIMIT` while exploring. In an org with real records, prefer counts and Ids over names and contact details (sf-guardrails section 3).
5. **Explain it** in one or two sentences, and say what it leaves out.

## Rules that prevent wrong answers

| Rule | Why |
|---|---|
| A zero-row result is checked before it is reported | It can mean no access, a wrong picklist value or a wrong date, not "none" |
| `null` is handled on purpose | `Status__c != 'Closed'` also returns blank rows; add `AND Status__c != null` if they should not count |
| Use date literals | `LAST_N_DAYS:30`, `THIS_QUARTER`. No quotes around dates |
| Filter picklists on the API value | The label may have been renamed |
| `COUNT()` and `COUNT(Id)` differ | `COUNT()` stands alone; `COUNT(Id)` works with `GROUP BY` |
| Deleted and archived rows are missing | Add `--all-rows` (CLI) or `ALL ROWS` (Apex) when they matter |
| Never put user input into a query string | In Apex use bind variables |

Patterns for joins, "records without", duplicates and error messages: `references/patterns.md`.

## When it is slow or hits a limit

1. Filter on an indexed field: `Id`, `Name`, `OwnerId`, `CreatedDate`, `SystemModstamp`, `RecordTypeId`, lookups, and fields marked External Id or Unique.
2. Avoid what cannot use an index well: `LIKE '%text'`, `!=`, `NOT IN`, and filters on most formula fields.
3. Check the plan in Developer Console (Query Plan). A cost above 1 means a full scan.
4. For large exports use `sf data export bulk`. Exports of real records need the owner's agreement.

## Output

```text
Question : <one line>
Query    : <SOQL>
Returns  : <what a row is, and the count>
Leaves out: <blank values, inactive users, deleted rows, records you cannot see>
Run it   : sf data query --query "<SOQL>" --target-org <alias>
```

If the person will need the answer every week, suggest a report instead of a query.

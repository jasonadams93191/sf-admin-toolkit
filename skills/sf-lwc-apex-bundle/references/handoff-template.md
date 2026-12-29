# <Feature name>: component handoff

| | |
| --- | --- |
| Prepared for | <recipient name or role> |
| Target org | `<alias>` (<sandbox / production>) |
| Bundle | `<feature>-bundle-v<N>.zip` or `<repo>@<commit>` |
| Date | <YYYY-MM-DD> |

## Summary

<Two or three sentences: what the components show, which page they sit on, and
which records they read.>

> **Assign the permission set first.** `<Permission_Set_Name>` grants the object,
> field and Apex access the components need. Without it they load nothing or show
> an access error.

## Components

### 1. `<componentName>`

<One paragraph: what the user sees and does.>

| Object | Fields read | Purpose |
| --- | --- | --- |
| `<Object>` | `<Field__c>`, `<Field2__c>` | <role in this view> |

Apex: `<ControllerName>.<methodName>(<params>)` returns `<DTO name>`, a
<one-line shape description>. Source: `force-app/main/default/classes/`.

States: loading spinner, "No <items> yet" when empty, error banner with the
server message when the call fails.

### 2. `<componentName>`

<Same shape as above, or delete this section.>

## Where the data comes from

<Flow, integration, manual entry or another process. Name the trigger
condition, so the reader knows why a record might show nothing.>

## Deploy

1. Validate: `sf project deploy validate --source-dir force-app --target-org <alias> --test-level RunSpecifiedTests --tests <ControllerTest>`
2. Deploy the validated job: `sf project deploy quick --job-id <id> --target-org <alias>`
3. Assign: `sf org assign permset --name <Permission_Set_Name> --target-org <alias>`

## Page setup

1. In a sandbox, open Lightning App Builder on the `<Object>` record page (clone
   the current page if it is shared).
2. Add `<componentName>` to <region / tab>.
3. Save and activate with a narrow assignment (app, record type, one test
   profile). Test on a real record.
4. When it works, widen the assignment or move the page to the target org
   with the components (retrieve and deploy the FlexiPage; do not rebuild it
   by hand).
5. Confirm the activation did not replace a page another team relies on.

## Tests and checks

| Check | Result |
| --- | --- |
| Apex tests (`<ControllerTest>`) | <pass/fail, coverage %> |
| Jest tests | <pass/fail> |
| Code Analyzer | <counts by severity> |
| Non-admin access test | <pass / not tested> |

## Known limits

- <for example: shows the 50 most recent open cases only>

## References

- Design notes: `docs/<design>.md`
- Contact for questions: <name or channel>

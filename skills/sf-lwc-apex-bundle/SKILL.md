---
name: sf-lwc-apex-bundle
description: Build and ship a paired Lightning Web Component and Apex controller as one deployable bundle, with one composite SOQL per controller method, DTO-shaped responses, Apex and Jest tests, a permission set and handoff notes. Use for "build an LWC", "LWC with an Apex controller", "record page component", "package these components", "bundle this up for the admin".
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# LWC and Apex bundle

A component that works in your scratch org often fails in the next org: missing field access, no permission set, N+1 queries, no tests, and no note telling the admin how to put it on the page. This skill ships the component, its controller, its tests, its access and its instructions together.

## When to use

- A new LWC that reads Salesforce data through Apex and sits on a record, app or home page
- Packaging existing components so another admin or developer can deploy them
- Reworking a slow component that fires many server calls

Skip it for Aura (migrate first), Apex-only work with no UI, and components that need only Lightning Data Service (`lightning-record-form`, `getRecord`); those need no controller.

## Tools

| Need | Salesforce DX MCP server tool | CLI alternative |
| --- | --- | --- |
| Component guidance | `guide_lwc_best_practices`, `guide_lwc_development` | Salesforce docs |
| Base component lookup | `explore_lbc_components` | Component Library |
| Jest tests | `create_lwc_jest_tests`, `review_lwc_jest_tests` | `npm run test:unit` |
| Static analysis | `run_code_analyzer`, `scan_apex_class_for_antipatterns` | `sf code-analyzer run` |
| Apex tests | `run_apex_test` | `sf apex run test --code-coverage` |
| Schema check | `run_soql_query` (Tooling option) | `sf sobject describe` |

Tool names may vary by server version. Deploys go through `sf-deploy`.

## Core principles

### 1. One composite SOQL per controller method

Each `@AuraEnabled(cacheable=true)` method runs one parent query with child subqueries and returns DTOs. If the objects have no relationship path, run a small fixed number of bulk queries in the same method and merge them. Never query in a loop, and never make the LWC call back for each row.

```apex
public with sharing class AccountOverviewController {
    @AuraEnabled(cacheable=true)
    public static AccountOverviewDTO getOverview(Id accountId) {
        List<Account> rows = [
            SELECT Id, Name, Industry, AnnualRevenue,
                (SELECT Id, Name, StageName, Amount, CloseDate
                   FROM Opportunities WHERE IsClosed = false ORDER BY CloseDate LIMIT 50),
                (SELECT Id, CaseNumber, Subject, Status, Priority
                   FROM Cases WHERE IsClosed = false ORDER BY CreatedDate DESC LIMIT 50)
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
        ];
        return rows.isEmpty() ? AccountOverviewDTO.empty() : AccountOverviewDTO.fromRecord(rows[0]);
    }
}
```

`WITH USER_MODE` enforces object and field access and sharing for the running user. A field the user cannot read throws an exception; catch it and rethrow an `AuraHandledException` with a clear message.

### 2. DTOs, not SObjects

| Rule | Why |
| --- | --- |
| `@AuraEnabled` on every property the LWC reads | Serialization |
| A static `fromRecord` or `fromRows` mapper | One place to change when the schema changes |
| Derived values (totals, days open, badge variant) computed here | Keeps the LWC thin and testable |
| Only primitives and nested DTOs | No SObject shapes leak into JavaScript |

Inner classes on the controller are fine; move to a sibling class when two controllers share a DTO.

### 3. LWC structure

| File | Contents |
| --- | --- |
| `name.js` | `@api recordId`; `@wire` the controller; getters for computed display values; explicit loading, empty and error states |
| `name.html` | `lightning-card`, `lightning-datatable`, `lightning-formatted-*`, `lightning-spinner`. Use base components over hand-built markup |
| `name.css` | Scoped styles using SLDS styling hooks, no hard-coded colours |
| `name.js-meta.xml` | `isExposed` true, the right `target` (`lightning__RecordPage`, `lightning__AppPage`), `objects` restriction in `targetConfig` |

"No records" and "the call failed" must look different. An Apex error never reaches the user as an empty list: the controller throws, the LWC shows the message, and the admin can find it.

### 4. Tests are part of the bundle

Apex test class per controller:

- `@testSetup` creates its own data; never `SeeAllData=true`
- Happy path, empty result, and each error branch
- A run as a non-admin user (`System.runAs`) with only the bundle permission set, proving access works
- Target 85 percent or more; 75 percent is the deploy floor, not the goal

Jest tests per LWC (`create_lwc_jest_tests`): renders data, renders the empty state, renders the error state, and mocks the wire adapter.

### 5. The permission set ships with the code

Name it for the feature, for example `Account_Overview`. It grants:

- Read on every object the controller queries
- Read field access on every field the controller and LWC read
- Apex class access on every controller
- Tab or app visibility if relevant

Two access rules that are easy to get wrong:

- **Allowlists live on the server.** If the component sends values that must come from a fixed list (field names, labels, event types), the controller checks membership and rejects the rest. A list in JavaScript or a regex on the server is not a boundary. Add a test that sends an off-list value and asserts it is rejected.
- **Controller-only writes get no user grant.** If only the controller should write an object, the permission set grants users no create or edit on it. Then check effective access across profiles, other permission sets and groups, because a grant elsewhere reopens the standard API path. In a sandbox, confirm that a direct API insert as a normal user is denied; if you did not test it, say "not tested", not "denied".

### 6. Handoff notes are a deliverable

Fill `references/handoff-template.md` for every bundle. It names the permission set, every object and field read, each Apex method, where the data comes from, and the exact page setup steps.

## Bundle layout

```text
<feature>-bundle/
  sfdx-project.json
  force-app/main/default/
    classes/        Controller.cls, ControllerTest.cls (+ meta.xml)
    lwc/<name>/     name.js, name.html, name.css, name.js-meta.xml, __tests__/name.test.js
    objects/        only if the bundle adds objects or fields
    permissionsets/ Feature_Name.permissionset-meta.xml
  docs/
    handoff.md
```

Naming: controllers PascalCase with a `Controller` suffix, LWCs camelCase, permission sets in `Feature_Name` form, no personal or company prefixes unless the org's convention requires one (see `sf-best-practices`).

## Split or combine

| Two components | One component |
| --- | --- |
| Summary-plus-detail shape where users want one without the other | One view, or two views over mostly the same data |
| The views answer different questions | Conditional sections are enough |

When unsure, ship one and split later.

## Page placement

Build and test the Lightning page in a sandbox. Activate with a narrow assignment (app, record type, one test profile) first, test on a real record (the App Builder canvas is not interactive), then widen. If production is the target, retrieve the finished FlexiPage and deploy it with the components through `sf-deploy`; do not rebuild it by hand in production, and check the activation does not replace a page another team owns.

## Verification checklist

- [ ] Every controller method has one composite query or a fixed small set of bulk queries
- [ ] `with sharing` and `WITH USER_MODE` (or explicit access checks) on every query
- [ ] Every field in HTML, JS and SOQL exists (`run_soql_query` on `FieldDefinition`)
- [ ] Empty and error states render differently
- [ ] Apex tests pass at 85 percent or more, including a `System.runAs` non-admin test
- [ ] Jest tests pass
- [ ] `run_code_analyzer` shows no high-severity findings
- [ ] Server-side allowlist tested with an off-list value, where one applies
- [ ] Permission set covers every object, field and class; no stray write grants
- [ ] Bundle validates in a sandbox (`sf project deploy validate`) before any real deploy
- [ ] Handoff notes complete; reviewed with `sf-critic` if it goes to someone outside the team

Related skills: `sf-design`, `sf-build`, `sf-deploy`, `sf-verify`, `sf-security-performance-review`, `sf-metadata-traps`.

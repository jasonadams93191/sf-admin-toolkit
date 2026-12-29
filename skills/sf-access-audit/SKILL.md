---
name: sf-access-audit
description: Explain or audit Salesforce access - why a user can or cannot see something, what a permission set grants, who holds powerful permissions, and which sets overlap or are unused. Use for "why can't X see this", "who can edit this field", "permission set audit", "compare these two users", "clean up permissions".
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# Access audit

Two jobs: answer one access question, or audit the whole permission model. Both read only. Changes go through sf-build and sf-deploy (metadata) or a separately confirmed assignment.

Read sf-guardrails first. Queries are in `references/queries.md`; load it when you start querying. Run them as an admin, because results are limited to what the running user may see.

## How access adds up

A user gets the **sum** of their profile, permission sets and permission set groups. Only a muting permission set takes anything away, and only inside its own group. So "remove it from this set" works only if no other source grants it.

## Job 1: one access question

Work down the list and stop at the first failure. Each layer hides everything below it.

| # | Layer | If it fails, the user sees |
|---|---|---|
| 1 | User active, not frozen, right licence | Cannot log in, or the permission cannot be assigned |
| 2 | App and tab visible | No tab |
| 3 | Object permission (Read, Create, Edit, Delete) | No object, or no New or Edit button |
| 4 | Record access (OWD, role, sharing rule, team, manual share) | "Insufficient privileges", or the record is missing from lists |
| 5 | Field-level security | The field is missing, blank in reports, or read-only |
| 6 | Record type and page layout or Dynamic Forms visibility | The field is missing on one record type only |
| 7 | Apex class, flow or custom permission access | A component or button errors |

Field missing for everyone on one page is layer 6. Missing for one person everywhere is layer 5.

Answer in this shape:

```text
Answer : <User> cannot edit My_Object__c.Amount__c because no assigned set grants Edit on the field.
Checked: layers 1 to 4 pass; layer 5 fails
Source : <who does have it, and through which set>
Fix    : assign <existing set> (also grants: <what else comes with it>)
```

Always say what else the fix grants. Prefer an existing set over a new one, and never fix one person's problem by editing a profile.

## Job 2: audit

| Check | Flag |
|---|---|
| Powerful permissions: Modify All Data, View All Data, Manage Users, Author Apex, Customize Application | Any holder who is not an administrator or a named integration user |
| Object-level View All, Modify All and View All Fields | Sensitive objects. View All Fields covers every future field too |
| Assignments through groups | Count these too; a query on set names alone misses them |
| Sets assigned to nobody active | Candidate to retire. Check flows, Apex and packages first |
| Overlapping sets | Two sets with the same grants, or one inside another |
| Sets named after a person or "temp" | Rename to a job, or retire |
| Temporary access | No `ExpirationDate`, or one that has passed |
| Permissions kept on profiles | Move to sets, one role at a time |
| Inactive users still holding sets | Clean up; see sf-user-lifecycle |

Report counts and API names. List people by name only for the powerful permissions, and only to someone entitled to see it.

```text
| # | Severity | Finding (with the number) | Evidence (query) | Fix | Who loses access |
```

"Who loses access" is required on every fix. Compute it before recommending the change: the set's holders, minus those who have the same grant from another source. If you cannot compute it, say so and do not recommend removal.

A whole-org health check is sf-org-audit. Checking that a deploy granted what it should is sf-verify.

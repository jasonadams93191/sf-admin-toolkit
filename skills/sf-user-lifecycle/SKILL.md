---
name: sf-user-lifecycle
description: Plan Salesforce user changes safely - onboarding a new user, moving someone to a new role, and offboarding a leaver without breaking flows, schedules or record ownership. Use for "new hire", "set up a user", "deactivate this user", "someone is leaving", "transfer their records", "copy this user's access", "free up a licence".
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# User lifecycle

Produces a checked plan. Every step that changes an org waits for the person's confirmation naming the org and the user (sf-guardrails). Assignments and record transfers are data writes, not deploys.

## Onboard

1. **Ask for the job, not "same as Sam".** Copying a user copies years of leftover access. Use the similar user as a starting list, and drop anything the job does not need.
2. **Check the licence.** `SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense WHERE Status = 'Active'`. Permission set licences are separate (`PermissionSetLicense`).
3. **Pick** a minimal profile, the role (it drives record access), and permission sets or a group for the job. Give temporary access an expiration date.
4. **Set** email, time zone, locale, manager, federation ID if single sign-on is used, queues, public groups and app-level assignments.
5. **Test as the user**, not as an admin: open the app, open one record of each main type, create one in a sandbox, run their main report. If something is missing, use sf-access-audit.

Usernames are unique across all of Salesforce, not only your org, and need not be a real email address.

## Move to a new role

List what they hold now, what the new job needs, and the difference both ways. **Removing the old access is the step people skip.** Then check open records, queue membership, approval steps, and reports or dashboards that run as them. A role change recalculates sharing; schedule it outside busy hours if they own many records.

## Offboard

**1. Stop access now.** Freeze the user (Setup, Users, Freeze). It blocks login at once and changes nothing else, so there is time to check the rest. It does not free the licence. Also revoke their OAuth tokens and end active sessions.

**2. Find what depends on them** before deactivating:

| Depends on the user | Where to look |
|---|---|
| Scheduled Apex and other jobs | `SELECT CronJobDetail.Name, State, NextFireTime FROM CronTrigger WHERE OwnerId = '<005 Id>'` |
| Dashboards that run as them | `SELECT Title FROM Dashboard WHERE RunningUserId = '<005 Id>'` |
| Scheduled reports, report subscriptions | Setup, Scheduled Jobs |
| Default workflow user, lead owner, case owner, automated case user, Web-to-Lead creator | Process Automation, Lead, Support and Web-to-Lead settings |
| Assignment, escalation and auto-response rules | Setup, or a text search of retrieved source |
| Approval processes, delegated approvers, pending approvals | `SELECT COUNT() FROM ProcessInstanceWorkitem WHERE ActorId = '<005 Id>'` |
| Flows, email alerts, validation rules that name them | Search retrieved source for their username and Id |
| Integrations, connected apps, Apex email services | `SELECT AppName, LastUsedDate FROM OauthToken WHERE UserId = '<005 Id>'`, and ask |
| People who report to them | `SELECT COUNT() FROM User WHERE ManagerId = '<005 Id>' AND IsActive = true` |

If an integration logs in as this person, stop. Move it to its own integration user first.

**3. Move their records.** Count by object with `SELECT COUNT() FROM <Object> WHERE OwnerId = '<005 Id>'`. Agree the new owner per object with the manager. Open work moves; closed records can often stay. Transferring fires automation and can send email, so test one record and turn off notifications first. Over a handful of records, follow the bulk data steps in sf-deploy.

**4. Deactivate**, then read back `IsActive = false`. Salesforce reports one blocking dependency at a time; fix it and try again. Users cannot be deleted, and their history stays.

**5. Afterwards:** remove permission sets and licences, queue and group membership, and check for failed jobs and flow error emails for a week.

## Output

```text
User   : <username>   Org: <alias>   Action: onboard | move | offboard

| # | Step | Finding or value | Who does it | Status |

Blocked by : <what must be fixed before the next step>
Not checked: <settings that could not be read>
```

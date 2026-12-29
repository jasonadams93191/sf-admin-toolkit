---
name: sf-fix
description: Fix a reported Salesforce defect with proof - reproduce it first and capture evidence, find the root cause, write a failing test, fix, redeploy, re-run the exact same reproduction, and sweep callers and regressions before anyone says "fixed". Use for "fix this bug", "X is broken", "this isn't working", "troubleshoot", or before telling users an issue is resolved.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Salesforce defect fix

## The rule

**"Fixed" means the original reproduction now passes.** Not "the deploy succeeded", not "the code looks right", not "it should work now". If the failure was never reproduced, the fix cannot be proven.

Read sf-guardrails first. All deploys go through sf-deploy; proof of access and behaviour uses sf-verify.

## Tools

| Need | MCP tool (`@salesforce/mcp`; names vary by version) | CLI |
|---|---|---|
| Org and user | `list_all_orgs`, `get_username` | `sf org list --json` |
| Query and Tooling | `run_soql_query` | `sf data query [--use-tooling-api]` |
| Retrieve | `retrieve_metadata` | `sf project retrieve start` |
| Tests | `run_apex_test` | `sf apex run test` |
| Static checks | `run_code_analyzer`, `scan_apex_class_for_antipatterns` | `sf code-analyzer run` |
| Debug logs | - | `sf apex tail log`, `sf apex get log` |

## Phase 1 - Reproduce before fixing

1. **Pin down the exact failure.** What did the user do (steps, record type, object)? What happened (exact error text, wrong value, missing record)? What should have happened? When did it start; always or intermittent? **Which user and profile?** Permission problems often look like logic bugs.
2. **Reproduce in a sandbox.** Never debug in production. If the sandbox lacks the data shape, create an invented record that matches it.
3. **No usable sandbox?** Reproduce with an Apex test that rolls back, or read-only from the failing transaction (debug log, Ids, `COUNT()`, non-sensitive fields). No trial edits or debug-only deploys in production.
4. **Capture the evidence** - this is what the fix is measured against:

```
REPRODUCTION - captured <YYYY-MM-DD hh:mm>
Org      : <alias> (sandbox)
User     : <test user> (<profile>, <permission sets>)
Steps    : 1. Create My_Object__c, record type Standard
           2. Set Start_Date__c = 2026-01-15
           3. Save
Expected : Due_Date__c = 2026-02-14
Actual   : Due_Date__c = null
Evidence : record 0Xx..., debug log 07L...
```

5. **Cannot reproduce? Stop and say so.** List every environment, user and step tried and what you need next. Do not fix speculatively.

Set a severity from impact, not from a scanner:

| Severity | Meaning |
|---|---|
| Critical | Production blocked, or data wrong or lost, no workaround |
| Major | Broken for a role or record type; a workaround exists |
| Minor | Cosmetic, or a rare edge case with no data effect |

A suspected data exposure or access-control hole is always handled as critical.

## Phase 2 - Root cause

Find the actual cause, not the nearest plausible one.

- Read the debug log of the reproducing transaction.
- Check the order of execution: before-save flows, triggers, validation rules, after-save flows, managed-package automation, roll-ups.
- **Is it access?** Missing FLS or sharing often shows up as null values or "missing" records. For "X cannot see or save": read the error, find the gate (FLS, class access, custom permission, sharing), compare the failing user's sets with a user for whom it works, compute effective access (sf-verify section 4).
- **Is it managed-package behaviour?** Managed automation can re-derive values after your code runs.
- **Was it working before?** Check `SetupAuditTrail` and recent `DeployRequest` rows.
- **Was it already failing?** Check `ApexTestResult` history before blaming the latest change.
- **Right record?** When a parent-level result looks wrong, list sibling child records; the user may have acted on another one.

Rules for diagnosis:

- **One hypothesis at a time.** Write `H1: <cause> because <evidence>`, test it with the smallest change that could prove it wrong, one variable per test, and record the result.
- **Multi-hop defects** (LWC to Apex to flow to an integration): log what enters and leaves each boundary, and as which user, once before forming H1.
- **State the root cause before proposing a fix**, and mark it `observed` (you made the bug appear and disappear) or `inferred`. A production fix on an inferred cause needs the owner's explicit go.
- **Two failed fixes on one defect: stop.** Write up H1..Hn, what each fix changed and why it failed, and ask whether the design itself is wrong.

## Phase 3 - Fix

- **Smallest change that addresses the root cause.** Adjacent problems you notice are separate tickets; bundling them makes verification ambiguous.
- **Retrieve first.** Every component the fix touches is retrieved from the target org immediately before editing. Never deploy a partial permission set, group, profile or object file (sf-guardrails section 4).
- **Write the failing test first.** An Apex test that fails before the fix and passes after is the logic evidence. Record `Class.method` and both run Ids. If the defect cannot be tested in Apex, say why and name what stands in.
- **List every writer.** Before editing, find every code path that creates or updates the object the fix touches, and every test that counts its records; a fix in one writer often breaks another's assertions.
- **A fix that accepts more needs must-still-refuse tests.** When loosening a matcher, parser or validation, write the near-miss cases it must still reject before changing the code.
- **Re-read assertions when the cause changes.** If diagnosis moves the root cause, update or remove assertions written for the old one in the same change.
- Run static analysis on the changed Apex and LWC (`run_code_analyzer`, `scan_apex_class_for_antipatterns`); fix severity 1-2 findings, list the rest.
- If the fix needs a changed requirement, stop: that is a change request, not a defect.

## Phase 4 - Prove it in the sandbox

Re-run the **exact** Phase 1 reproduction: same steps, same user, same data shape.

```
VERIFICATION - <YYYY-MM-DD hh:mm>
Reproduction re-run : PASS
Expected            : Due_Date__c = 2026-02-14
Actual              : Due_Date__c = 2026-02-14
Root cause          : observed | inferred
Failing-case test   : MyServiceTest.dueDateSetFromStart - failed <run Id>, passes <run Id>
```

Still failing: back to Phase 2. Do not go to production.

## Phase 5 - Regression sweep

| Check | Why |
|---|---|
| All tests on affected classes | Obvious regressions |
| The adjacent path (other record types, sibling processes) | Fixes often move the bug next door |
| Boundaries: null input, missing related record | Edge cases |
| Every user the path runs as: a non-admin profile, integration user, site guest, Automated Process | Works as admin, fails for staff |
| Callers of a changed shared class, trigger or flow | Untested consumers break (sf-deploy section 3) |
| Every entry point of a changed controller (all LWCs, Aura, Visualforce pages, exports using it) at the failing record's size | One page fixed, another broken |
| Bulk: 200 records | Works on one, fails at volume |
| BEFORE/AFTER in the same org state for flow changes | A stale baseline hides side effects |

State explicitly what you tested and what you did not.

## Phase 6 - Deploy to production

Through sf-deploy only: validate first, `RunSpecifiedTests` including the failing-case test and callers' tests, quick deploy, explicit typed confirmation naming the org. Never bundle unrelated fixes. The manifest records the defect, root cause (observed or inferred) and test run Ids.

If a guard or check blocks a command, fix the command (target, flags, scope); never relaunch it unchanged or work around the guard.

## Phase 7 - Verify in production before telling anyone

This is the step that gets skipped, and skipping it is the whole problem. Sandboxes differ from production in data, configuration and package versions.

- Where safe and reversible and the owner agrees: re-run the reproduction with an invented record, confirm, delete it, re-query by Id.
- Otherwise: run the failing-case test in production (it rolls back), then read back the next real event, or have the affected user repeat the steps.
- Or check a real record that showed the bug, reading Ids, `COUNT()` and non-sensitive fields only.

```
PRODUCTION VERIFICATION - <YYYY-MM-DD hh:mm>
Reproduction re-run in production: PASS
Evidence: <test run Id | record Id (invented, deleted) | event read back>
```

If the fix answered a reviewer's or verifier's FAIL, have someone other than the fixer re-verify, briefed with the original claim, reproduction and evidence pointers only - not the fixer's reasoning.

## Phase 8 - Tell the requester

Only now, with the evidence:

```
Fix deployed - <issue>
What was wrong  : <root cause in plain language>
What changed    : <the fix>
How we verified : reproduced the failure, applied the fix, re-ran the same scenario in production
Verified at     : <timestamp>
Also checked    : <adjacent areas, no impact found>
Not covered     : <anything out of scope, said plainly>
```

If production verification is impossible, say so: "Deployed, monitoring" is honest; "fixed" without proof is not.

## Hard rules

- Never say "fixed" without re-running the original reproduction, in production.
- Never fix what you could not reproduce.
- Never debug in production; reproduce in a sandbox or with a rolled-back test.
- The failing-case test is the logic evidence: fails before, passes after, run Ids recorded.
- Two failed fixes on one defect stop the loop.
- Retrieve before redeploy; never deploy partial permission files.
- One defect per deploy; always run and report the regression sweep.
- Invented test data only; delete what you create.

Related: sf-guardrails, sf-deploy, sf-verify, sf-metadata-traps, sf-security-performance-review, sf-critic.

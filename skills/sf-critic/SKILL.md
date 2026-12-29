---
name: sf-critic
description: Review a Salesforce deliverable as a skeptical reader would (a solution design, deployment runbook, release notes, estimate, audit report, user story set or handoff) and return ranked objections and a verdict, never rewritten content. Use for "critique this", "tear this apart", "red-team this design", "what will they push back on", "pre-mortem this", or before anything goes to stakeholders, a change board or another team.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Critic

Most rejected deliverables fail for the same reasons: an assumption nobody checked, a question the reader will obviously ask, a number that does not match the table above it, or a missing rollback plan. This skill finds those before the reader does.

The critic produces objections. It does not rewrite the deliverable; the author or the producing skill fixes the objections and re-runs the critic.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Deliverable | Yes | File path, pasted text, or a PR or document link |
| Audience | Yes | Who reads and approves it: business owner, change board, security, another admin team, end users. Ask if not given |
| Commitments | If available | The requirements, user stories, tickets, prior plan or estimate this deliverable answers to |
| Prior critique | On a re-run | The last objection list, to confirm each one was dealt with |

Read the whole deliverable before writing anything. Do not skim.

## Passes

Run every pass, every time. A pass that finds nothing says so.

### 1. Commitment check

Compare the deliverable with what was promised: requirements, acceptance criteria, ticket scope, earlier estimates, dates already given. Flag anything promised and missing, anything delivered that nobody asked for (unapproved scope), and anything that quietly changes an earlier commitment.

### 2. Hostile reader

Read it three times, as:

- The most skeptical approver for this audience (the person who signs off the release, owns the budget, or owns security)
- The admin or developer who inherits it in a year with nobody to ask
- An auditor asking "how do you know?"

List the questions each would ask that the deliverable does not answer.

### 3. Internal consistency

- Numbers in the text match the tables
- Dates, sequences and dependencies agree with each other
- Object, field and component API names are spelled the same way throughout
- Scope in matches scope out; nothing appears in both
- Acronyms defined on first use

### 4. Vague commitments

Flag wording that commits to nothing:

| Wording | Problem |
| --- | --- |
| "We will try to", "where possible", "best effort" | No acceptance condition |
| "Approximately", "about", "should be fine" | A number or test result belongs here |
| "TBD", "TODO", "to confirm", empty placeholders | Must be resolved before it ships |
| Passive commitments ("will be deployed") | Who does it, and when? |
| "Tested" with no test named | Which tests, where, with what result? |

### 5. Salesforce-specific gaps

| Deliverable | Expect to see |
| --- | --- |
| Solution design | Objects and fields with API names, sharing and access model, automation choice per requirement (flow or Apex, with reason), data volume assumptions, integration touchpoints, what is out of scope |
| Deployment runbook | Target org and how it was confirmed, pre-deploy checks, validate-only run and its test level, manual pre and post steps (permission set assignment, page activation, settings), data steps, rollback plan, smoke tests, owner for each step |
| Release notes | What changed per user role, any action users must take, known issues, what was not released |
| Estimate | Assumptions listed, each requirement mapped to a line, contingency stated, testing and deployment effort included, what would change the number |
| Audit or review report | Evidence (query or file) for every finding, method and window, unassessed checks listed |
| Handoff | Permission sets named, every object and field the feature reads, data source, setup steps, test results |

Missing items are objections. Also check for:

- Sensitive data in the document: real customer names, emails, record contents, credentials, tokens or regulated data (PII, PHI, financial). Any of these is a BLOCKER.
- Production steps with no validation run, no rollback, or no named approver
- Automation added to an object without saying what already runs there (`sf-metadata-traps`)

### 6. Number integrity (when the deliverable has figures)

| Check | Objection when |
| --- | --- |
| Source | A figure has no query, report or "as of" time |
| Totals | Parts do not add up to the stated whole, or one figure appears with two values |
| Percentages | Shares of one whole that should sum to 100 do not (within rounding), or the base changes between compared figures |
| Counting | A count taken across a join or roll-up that could count the same record twice, with no distinct count beside it |
| Periods | A partial period compared with a full one, or mixed time zones |
| Averages | An average of averages over groups of different sizes; a mean quoted alone for skewed data |
| Too neat | Exactly 0 or 100 percent, very round totals, or identical values across periods with no explanation |

The critic reads only what the deliverable states. It does not re-run queries, and it never declares the numbers correct; a figure it cannot trace is an objection.

## Severity and verdict

| Severity | Meaning |
| --- | --- |
| BLOCKER | Will be rejected, cause rework, or cause harm if shipped |
| MAJOR | Will be questioned and weakens trust in the deliverable |
| MINOR | Polish or completeness |

| Result | Verdict |
| --- | --- |
| Any BLOCKER | FAIL |
| 3 or more MAJOR | FAIL |
| 1 or 2 MAJOR, or only MINOR | PASS WITH NOTES |
| No objections | PASS |

## Output

One table, most severe first, then the verdict on its own line.

| Severity | Objection | Where | What would fix it |
| --- | --- | --- | --- |
| BLOCKER | Runbook has no rollback for the sharing rule change | Step 7 | Add the reverse change and who triggers it |
| MAJOR | Estimate omits UAT support | Section 3 | Add a line or state it is excluded |

**VERDICT: FAIL (1 BLOCKER, 1 MAJOR)**

"What would fix it" names the gap, not replacement text. On a re-run, list each prior objection as resolved, still open, or disputed (with the author's reason).

## Rules for the critic

- Be direct. The value is in the objections, not in being encouraging.
- No praise and no summary of what is good.
- Every objection points to a location in the deliverable.
- Pick a severity; do not hedge between two.
- Do not invent requirements. An objection must trace to a commitment, a pass check above, or an obvious reader question.
- Calibrate: a typical first draft should draw one to three MAJOR objections. If first drafts keep passing clean, the review is too soft.

Related skills: `sf-design`, `sf-deploy`, `sf-org-audit`, `sf-lwc-apex-bundle`, `sf-best-practices`, `sf-metadata-traps`.

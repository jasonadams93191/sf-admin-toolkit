# Claude practice guide

A short path from "I ask Claude questions" to "I hand Claude work and trust the result". Read parts 1 to 3 (about 15 minutes), then do the exercises over a week or two.

You need Claude Code with this plugin installed (see [Install](../README.md#install)). Exercises 1 to 3 need no Salesforce org. Exercises 4 to 6 need a sandbox or a personal Developer Edition org, never production.

**Data rule for everything here:** use invented data only. Do not paste client names, record contents, exports or credentials into a prompt, a file or a commit.

## 1. Prompting

Claude can read your files and your org. It cannot read your mind, a decision made on a call, or what "done" means to you. Put those in the prompt.

| Part | Question it answers | Example |
|---|---|---|
| Goal | What should be true at the end? | "Case owners get a task when a case sits in New for 2 days" |
| Context | What can Claude not find by itself? | "We agreed to use a flow, not Apex" |
| Limits | What must it not do? | "Sandbox `dev1` only. Do not deploy" |
| Check | How will it prove the work? | "Show me the test you ran and its output" |

| Instead of | Try |
|---|---|
| "Fix the due date" | "In sandbox `dev1`, saving a case with a start date leaves Due Date blank for non-admin users. Reproduce it first, tell me the root cause, then propose a fix. Do not deploy." |
| "Is this flow good?" | "Review this flow for bulk safety and missing fault paths. List problems by severity, each with the element name. Do not rewrite it." |
| "Build an intake object" | "Interview me until you could write the spec for an intake object, then write it to `SPEC.md`. Do not build anything yet." |

Habits that pay off:

- **Plan before big changes.** Use `/plan <task>`, read the plan, correct it, then let Claude start. Fixing a plan is cheaper than fixing a build.
- **Hand over the thing itself.** Type `@` and a file path, or paste the screenshot or the exact error text, instead of describing it.
- **Ask for evidence.** "Done" is a claim. A query result, a test run or a deploy Id is evidence.
- **Correct early and precisely.** "Wrong object, use `Case`, keep the rest" works better than "try again".
- **Skip the magic words.** "Think harder" and ALL CAPS do little. Use `/effort high` for a hard problem and `/effort low` for quick back-and-forth.

## 2. Context habits

Context is everything Claude is holding in this conversation: your messages, files it read, query results, loaded skills. Current models hold a lot, so you will rarely run out. Focus is the real reason to manage it: old, unrelated material makes answers worse and costs more.

| Situation | Do this |
|---|---|
| Starting an unrelated task | `/clear` |
| Same task, long conversation | `/compact keep the field list and the open questions` |
| Curious what is using space | `/context` |
| Quick side question | `/btw <question>`, which stays out of the conversation |
| Claude went down a wrong path | `/rewind` to a point before it, then prompt better |
| Coming back to earlier work | `/rename` it before you leave, `/resume` to return |
| Correcting the same thing a second time | Put it in `CLAUDE.md` |
| Repeating the same steps a third time | Make it a skill |

**Put information where it costs least.** This is the main idea behind working well with Claude:

| Where | When it loads | Good for |
|---|---|---|
| Prompt | Once | This task only |
| `CLAUDE.md` | In full, every session | Short facts Claude cannot find itself: commands, decisions, gotchas |
| Skill | Name and description every session, the full text only when used | Procedures, such as how you deploy |
| File in the repo | Only when read | Specs, reference tables, long notes |

**Move work between sessions with a file, not a long chat.** Have Claude write the decisions to `SPEC.md`, run `/clear`, then start with "Build from `@SPEC.md`". The new session gets the decisions without the discussion that led to them.

**Ask for narrow reads.** "List the required fields on Case" beats "describe Case". Send bulk output to a file and ask for the summary.

## 3. Using this plugin's skills

A skill is a written procedure that Claude loads when your task matches its description. There are two ways to start one:

```text
Describe the task:   Why can't my users see the new field on Case in sandbox dev1?
Name the skill:      /sf-admin-toolkit:sf-verify check field access on Case in dev1
```

If you are not sure which skill fits, start with `/sf-admin-toolkit:sf-router` and your task. It states the route in one line before working. Read that line: it is your cheapest chance to correct course.

| You want to | Skill |
|---|---|
| Plan any multi-step Salesforce task | `sf-router` |
| Turn requirements into a spec | `sf-design` |
| Build, ship, then prove it | `sf-build`, `sf-deploy`, `sf-verify` |
| Fix something broken | `sf-fix` |
| Find holes in a document before others do | `sf-critic` |
| Give Claude lasting facts about an org | `sf-org-context` |
| Find out which skills you are missing | `skill-harvest` |

The [README](../README.md#skills) lists all of them.

Three behaviors to expect. They are deliberate, so do not work around them:

1. **It classifies the org first.** If it cannot tell what an org is, it treats it as production.
2. **It stops before production deploys, destructive changes and production data writes** until you type a confirmation that names the org. "Yes" is not enough.
3. **"Deployed" is not "done".** Done means `sf-verify` checked the live org.

Skills are instructions that Claude follows, not a technical lock. Your own Salesforce permissions are still the real limit on what can happen, so sign in with the least access the task needs.

## 4. Exercises

Do them in order. Each one has a pass condition, so you can tell whether it worked.

### Exercise 1: see your context (10 minutes, no org)

1. Open Claude Code in any project and run `/context`.
2. Ask Claude to read three long files and summarize each one. Run `/context` again.
3. Run `/compact keep only the three summaries`, then `/context` once more.
4. Run `/clear`, then ask what the three files said.

**Pass:** you can say what grew, what shrank, and why Claude could not answer step 4 from memory.

### Exercise 2: one task, two prompts (15 minutes, no org)

1. In a new session, prompt: "Write a validation rule for close dates."
2. Run `/clear`. Prompt again with all four parts from part 1: the goal, the context (object, who is exempt), the limits, and the check (three example records that should pass or fail).
3. Compare the two answers.

**Pass:** you can name at least two guesses Claude made in the first answer that it did not have to make in the second.

### Exercise 3: make Claude your critic (15 minutes, no org)

1. Ask Claude to write a one-page rollout plan for an invented change, such as a new required field on Opportunity. Save it as `plan.md`.
2. Run `/clear`, so the reviewer has not seen the reasoning behind the plan.
3. Run `/sf-admin-toolkit:sf-critic review @plan.md. The audience is a change board.`
4. Fix the top objections and run the critic again.

**Pass:** the second review confirms your fixes, and you disagreed with at least one objection for a reason you can state. A reviewer asked for problems will always find some.

### Exercise 4: give Claude lasting facts (30 minutes, sandbox, read-only)

1. In an SFDX project, ask: "Which record types and active validation rules does Case have in `<alias>`?" Note how much digging it takes.
2. Run `/sf-admin-toolkit:sf-org-context build a CLAUDE.md for <alias>. Cover Case only.`
3. Read the file. Delete any line that does not help you.
4. Run `/clear` and ask the step 1 question again.

**Pass:** the second answer takes less digging, and every generated fact in the file names the command that produced it.

### Exercise 5: fix a planted bug (45 minutes, sandbox)

1. In your sandbox, create a formula field on Case that is wrong on purpose. For example, a "Days Open" field that subtracts the dates in the wrong order.
2. Run `/clear`, then: `/sf-admin-toolkit:sf-fix Days Open on Case shows negative numbers in <alias>. Reproduce it before you change anything.`
3. Do not hint at the cause. Check that it reproduces the bug, states a root cause, and re-runs the same reproduction after the fix.

**Pass:** you have before and after evidence from the same test. If Claude said "fixed" without it, ask for it.

### Exercise 6: requirement to verified change (2 hours, sandbox)

Invented requirement: "When a high-priority case has had no update for 2 days, its owner gets a follow-up task."

1. `/plan` the work, or start with `/sf-admin-toolkit:sf-router`.
2. Use `sf-design` to write the spec. Answer its open questions, then approve it in words.
3. Run `/clear`, then have `sf-build` build from the spec file.
4. Use `sf-deploy` to validate, then deploy to the sandbox.
5. Use `sf-verify` to prove it works for a user who is not an admin.

**Pass:** you can point to the spec, the validation result and the verify report, and you ran `/clear` at least once without losing anything that mattered.

### Exercise 7: build your own skill (45 minutes, after two weeks of use)

1. Run `/sf-admin-toolkit:skill-harvest`. When it asks for sources, name only folders that hold no client material.
2. Pick the top item in the register and read its draft `SKILL.md`.
3. Cut anything Claude would do anyway. Keep your own steps, limits and checks.
4. Save it as `.claude/skills/<name>/SKILL.md` and use it on a real task.

**Pass:** the skill saves you from typing something you used to type every time.

## 5. When it goes wrong

| Symptom | Likely cause | Try |
|---|---|---|
| Claude built the wrong thing | It was missing something only you knew | Add the context, or ask it to interview you first |
| It said "done" and it was not | It had no check to run | Name the check in the prompt |
| Answers get worse over a long session | Unrelated material in context | `/clear`, then restart from a file |
| It ignores a line in `CLAUDE.md` | The file is too long | Cut it. If the rule can have no exceptions, use a hook or a deny rule |
| The wrong skill ran, or none did | Your wording did not match a description | Name the skill |
| It states a platform limit from memory | It did not check the docs | "Check the current Salesforce docs and give me the link" |

## 6. One-page habit list

- One task per session. `/clear` between tasks.
- Goal, context, limits, check.
- Plan first when the change is large or hard to undo.
- Read the route line.
- Ask for evidence, then read it.
- Corrected twice: `CLAUDE.md`. Repeated three times: a skill.
- Never put client data in prompts, files or commits.

## Sources

Claude Code commands and advice were checked on 12/29/2026 against the official [best practices](https://code.claude.com/docs/en/best-practices), [commands](https://code.claude.com/docs/en/commands) and [plugins](https://code.claude.com/docs/en/discover-plugins) pages. Commands change between versions, so type `/` to see what yours has.

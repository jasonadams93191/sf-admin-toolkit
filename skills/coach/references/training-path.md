# Training path

Eight short lessons. Two a week finishes in a month. Each one ends with a check that shows the skill, not just the reading.

| # | Lesson | You can then |
|---|---|---|
| 1 | Ask well | Get a usable first answer |
| 2 | Control context | Keep long work accurate and cheap |
| 3 | Teach Claude your project | Stop repeating background |
| 4 | Read an org safely | Answer org questions with evidence |
| 5 | Design, then build | Turn a request into source you can review |
| 6 | Ship and prove it | Deploy without surprises |
| 7 | Fix with proof | Close defects that stay closed |
| 8 | Multiply yourself | Turn repeated work into skills and parallel work |

## 1. Ask well

**Idea:** Give the goal, the limits, the inputs and how you will check the result.

**Do:** Take a request you have now. Write a prompt with those four parts. Start it in plan mode, read the plan and correct one thing before Claude does the work.

**Pass:** The plan needed no more than one correction, and the prompt says how to tell the work is done.

## 2. Control context

**Idea:** Everything in the session is reread on every message. Keep what helps the current task.

**Do:** Run `/context` and write down the total. Ask the `sf-org-reader` agent which required fields one object has. Run `/context` again. In a new session, ask for the full describe of the same object in the main chat and compare.

**Pass:** You can say which approach added less and when to use `/clear`, `/compact` and an agent.

**No org available:** Do the same comparison with a long file or log and any subagent.

## 3. Teach Claude your project

**Idea:** Facts for every session go in `CLAUDE.md`. Procedures go in skills. Rules for one folder go in `.claude/rules/`.

**Do:** Run `/sf-admin-toolkit:context-check` on a project. If you have an org connected, use sf-org-context to generate the org section.

**Pass:** `CLAUDE.md` is under 200 lines, and a new session answers a project question correctly without you explaining it.

## 4. Read an org safely

**Idea:** Classify the org first. Every claim comes with the query behind it.

**Do:** Ask what runs when a record is saved on one object: flows, triggers and validation rules. Ask for the query behind each item. Check one yourself in Setup.

**Pass:** You can state the org type, how you know it, and one thing the first answer could have missed.

## 5. Design, then build

**Idea:** Decide in the spec, not during the build.

**Do:** Pick a small change, such as two fields, a validation rule and a permission set. Run sf-design, review the spec, then run sf-critic on it. Fix the findings and run sf-build.

**Pass:** Every item in the source traces to the spec, and you can explain one choice, such as flow or Apex.

## 6. Ship and prove it

**Idea:** A successful deploy shows the metadata was accepted. It does not show that people can use it.

**Do:** Take the lesson 5 change through sf-deploy to a sandbox: validate first, then deploy. Run sf-verify, then sign in as a non-admin user and try it.

**Pass:** You have a verify report, and a non-admin user can use the change.

## 7. Fix with proof

**Idea:** A defect is fixed when the original steps now pass.

**Do:** In the same sandbox, break the lesson 5 validation rule on purpose. Use sf-fix to reproduce it, find the cause, fix it and repeat the same steps.

**Pass:** You have the same steps failing before the fix and passing after it.

## 8. Multiply yourself

**Idea:** Do it twice by hand, then make it a skill. Run independent tasks side by side.

**Do:** Run skill-harvest on your last 30 days of work and turn one finding into a skill. Then split a larger job into two independent tasks and run each in its own session or project thread.

**Pass:** The skill works in a new session without extra explanation, and you used it on real work.

## After the path

Once a month, run skill-harvest again, run `/sf-admin-toolkit:context-check`, and read the Salesforce release notes for the features you use most. Teach one lesson to someone else.

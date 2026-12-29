# New skill template

Copy the block below into `drafts/<skill-name>/SKILL.md` and fill it in. Guidance follows the template. Delete any section that does not apply rather than leaving it empty.

```markdown
---
name: <skill-name>
description: <What it does in one sentence>. Use when <situation>, or for "<trigger phrase 1>", "<trigger phrase 2>", "<trigger phrase 3>".
---

# <Skill title>

<One or two sentences: the outcome this skill produces and for whom.>

## When to use

- <Situation 1>
- <Situation 2>

Not for: <nearby work another skill owns, and which skill>.

## Inputs

| Input | Where it comes from | Default |
|---|---|---|
| <input> | <ask the user / a file / a tool> | <default or "ask"> |

## Steps

1. <Imperative step.> Check: <how to tell it worked>.
2. <Imperative step.>
3. <Imperative step.> If <known failure>, <what to do>.

## Output

<What is produced, its format and where it goes.>

## Checks before finishing

- <The mistake the evidence showed, and how to catch it>
- No client names, record contents or personal data in the output unless the user's task requires them.

## Tools

| Step | Tool | If it is missing |
|---|---|---|
| <n> | <tool or connector> | <fallback> |
```

## Guidance

| Part | Rule |
|---|---|
| name | Lowercase letters, digits and hyphens; matches the folder name; short and specific |
| description | The most important line: Claude picks a skill from it. Say what it does and when, and include the phrases the user actually types. Keep it under about 1,000 characters |
| Body length | Aim for 2-6 KB. Move long tables, examples or reference lists into `references/<topic>.md` and say in the step when to read them |
| Steps | Numbered, imperative, one action each. Put a check right after any step where the evidence showed a mistake |
| Scope | One skill, one job. If the draft needs "and also" in its description, consider two skills |
| Examples | Fictional only, with placeholders such as `<client>` or `<matter type>` |
| Unverified claims | Mark "verify before use" until checked against current docs |
| Safety | Any step that sends, deletes, deploys or writes to a live system says to confirm with the user first |
| Salesforce | If the skill touches an org, point to sf-guardrails for org safety and to the matching sf-* skill instead of repeating it |

## Before handing a draft to the user

- Read the description alone: would it trigger on the phrases in the evidence, and not on unrelated requests?
- Walk one fictional example through the steps.
- Confirm no sensitive data is in the file.
- Add the install note: Claude app, Customize > Skills (upload the folder as a zip); Claude Code, copy the folder into a skills folder.

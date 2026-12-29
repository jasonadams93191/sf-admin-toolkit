# Drafting rules for a new SKILL.md

- Frontmatter: `name` (lowercase, hyphens, matches the folder) and `description`. The description says what the skill does and when to use it, with 4-8 trigger phrases in the user's own words from the evidence.
- Body: a one-line purpose, a "When to use" section, inputs, then numbered steps in the imperative ("Open the report", not "The report should be opened").
- Keep it short: most skills fit in 2-6 KB. Move long reference tables to `references/` and point to them.
- Put the checks that catch the mistakes found in the evidence directly in the steps where they happen.
- Name the tools the steps use and what to do when a tool is missing.
- No sensitive data: placeholders and fictional examples only (see Privacy in `SKILL.md`).
- Mark every claim you could not verify as "verify before use".
- Tell the user how to add it: in the Claude app, Customize > Skills and upload the folder as a zip (or save it through a skill-creation flow); in Claude Code, copy the folder into a skills folder (`~/.claude/skills/` or the project's `.claude/skills/`), or into this plugin's `skills/` if they maintain it.

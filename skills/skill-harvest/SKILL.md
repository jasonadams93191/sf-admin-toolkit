---
name: skill-harvest
description: Mine the user's own work (folders, repos, documents, notes, past chats and projects, connected tools) for recurring workflows, repeated questions, gotchas, corrections and tool lessons in any domain, then deliver a ranked register of skill opportunities, suggested edits to existing skills and draft SKILL.md files for new ones. Read-only; drafts are proposals the user reviews and adds. Use for "what skills do I need", "harvest my workflows", "find what I keep repeating", "improve my skills", "audit my skills", "turn this into a skill", "what should I automate".
---

> Works across any domain, not only Salesforce. For Salesforce findings, point edits at the matching sf-* skill.

# Skill harvest

Find the work the user keeps doing by hand, the questions they keep re-asking and the mistakes they keep correcting, and turn the best of it into skills. The output is a ranked list, edit suggestions and drafts. Nothing is installed or changed for them.

## When to use

| Situation | Mode |
|---|---|
| "What skills do I need?", "find what I keep repeating", "what should I automate" | Full harvest |
| "Improve my skills", "audit my skills", "are my skills still right" | Full harvest weighted to existing skills (edits, merges, retirements) |
| "Turn this into a skill" about one chat, file or process | Single-source: skip ranking, go straight to check existing skills and draft |
| "Run it again", a weekly or monthly check | Incremental mode (below) |

Do not use it to build a skill the user has already fully described; draft it directly with the template in `references/skill-template.md`.

## Inputs to ask for

Ask once, in one message, for anything missing. Default the rest and say what you defaulted.

| Input | Ask | Default |
|---|---|---|
| Sources | Which folders, repos, documents, notes, past chats or Claude projects, and which connected tools (mail, calendar, chat, drive, Salesforce) may be read | Ask. Never assume access to a mailbox or chat tool |
| Off-limits | Any folder, client, matter or tool to skip entirely | None, plus the privacy rules below |
| Window | How far back | Last 30 days; 90 for a first run |
| Focus | Domains or skills to weight (for example reporting, intake, email) | All domains |
| Existing skills | Where their own skills live, beyond this plugin | This plugin's `skills/` folder and any skills listed in the session |
| Output folder | Where to write the register and drafts | Ask. If no folder can be written, return everything in chat |
| Drafts | How many new SKILL.md drafts in the first batch | 3 |

## Privacy (read before any source)

If the work involves client or regulated data (for example at a law firm), these rules hold in every mode.

- Never copy client names, party names, matter or case details, record contents, PII or PHI into findings, the register or a draft skill. Describe the pattern abstractly: "monthly intake report rebuilt by hand", not who it was about.
- A source that is clearly confidential client material (pleadings, medical records, settlement figures, client correspondence) is counted, not quoted. Note it as "client material, counted only" with its folder and date.
- Evidence quotes are short (a phrase, at most one line) and come from the user's own wording about the process, never from a record.
- Drafted skills use placeholders (`<client>`, `<matter type>`, `<report name>`) and fictional examples only.
- Do not send any source text to an outside service (web search, a doc lookup) to research it. Search with generic terms only.
- Credentials, tokens and passwords found in a source are never repeated; flag the file as "contains a secret" so the user can move it.

## The run

Work through these steps in order. Keep a short run log in the output folder (`00_log.md`): each step, what was read, counts, and anything skipped.

### 1. Inventory

- List every source the user named, with type, size or item count, and date range. Do not read content yet.
- List existing skills: this plugin's skills (sf-router, sf-guardrails, sf-design, sf-build, sf-deploy, sf-verify, sf-fix, sf-metadata-traps, sf-best-practices, sf-security-performance-review, sf-test-data-seed, sf-lwc-apex-bundle, sf-org-audit, sf-org-context, sf-critic, sf-casecloud) and any of the user's own. Record each skill's name and description.
- Anything that cannot be opened goes under "Not read" with the reason. Do not guess at its content.

### 2. Sample

Read a sample, not everything.

- Per source, read the most recent items first, then a spread across the window (for example the newest 10, then every fifth older item).
- Weight toward signal: files with "notes", "checklist", "how to", "steps", "template", "fix" in the name; chats with corrections ("no, I meant", "that's wrong", "again"); documents edited many times.
- Use file listings, names, dates and counts to measure frequency before opening anything.
- Stop a source once new items stop producing new patterns, and record where you stopped.

When the tool supports subagents, run one read-only subagent per source or per source group. Give each the privacy rules, the window, the extraction format below and a file to write. Subagents never write outside the output folder and never change a source. The lead merges their files, removes duplicates and re-checks any count that two agents disagree on.

### 3. Extract

For each signal, write one finding row:

| Field | Content |
|---|---|
| Pattern | What recurs, in abstract terms |
| Kind | Workflow, repeated question, gotcha, correction, tool lesson, template |
| Evidence | Source path or chat title, date, and a short quote or a count. Never record content |
| Frequency | How often in the window (count, or "weekly", "every new matter") |
| Cost | Rough minutes per occurrence, or the cost of the mistake when it happens |
| Domain | One category from `references/categories.md` |

No evidence, no row.

### 4. Cluster

Merge rows that describe the same need. Keep every evidence line under the merged row. A cluster seen in two or more sources, or three or more times in one, is a candidate; a single sighting stays in a "watch list" section.

### 5. Rank

Score each candidate: frequency times cost per occurrence gives estimated time saved per month. Raise a candidate one band when a mistake in it is costly (wrong data, a missed deadline, a privacy slip) even if it is rare. Break ties by lower effort.

### 6. Check existing skills

Before proposing anything new, compare each candidate against every existing skill's description and body.

| Result | Proposal |
|---|---|
| An existing skill covers it and is right | Drop it, or note that the user may not know the skill exists (a trigger-wording fix) |
| An existing skill covers it but is wrong, stale or missing a step | Edit |
| Two or more skills cover overlapping parts | Merge: name which one keeps it and what moves |
| A skill nothing in the evidence uses | Note as possibly retire; never propose deleting without the user's say |
| Nothing covers it | New |

Salesforce findings go to the matching sf-* skill: deploy problems to sf-deploy, metadata surprises to sf-metadata-traps, defects to sf-fix, org safety to sf-guardrails, and so on per sf-router.

### 7. Research before recommending tools

When a finding recommends a tool, connector, feature, formula or setting, check current documentation first (official docs or a doc lookup tool). Record the URL and the date checked beside the claim, or mark it "not checked". Do not recommend a feature from memory alone.

### 8. Draft

- Edits: for each edit, quote the existing text to change and the proposed replacement. Keep working text: never drop or weaken a safety rule, approval step, privacy rule or stop condition in an existing skill. If a change would remove one, say so and leave it in.
- New skills: one folder per draft, `<output>/drafts/<skill-name>/SKILL.md`, built from `references/skill-template.md`. Follow the drafting rules below.
- Merges: name the surviving skill, list the text that moves into it, and draft the merged description.

## Output formats

Write to the output folder (or chat if none):

| File | Content |
|---|---|
| `register.md` | The ranked register (columns below), then the watch list, then "Not read" |
| `edits.md` | One section per existing skill: why, the old text, the new text |
| `drafts/<name>/SKILL.md` | New skill drafts |
| `00_log.md` | Run log |

Register columns:

| Rank | Opportunity | Category | Evidence | Frequency | Est. time saved | Proposal | Effort |
|---|---|---|---|---|---|---|---|
| 1 | Short abstract name | From `references/categories.md` | 2-3 source refs with dates | Count or cadence in the window | Minutes or hours per month | New / Edit `<skill>` / Merge `<a>` into `<b>` | S / M / L |

End with a short summary in chat: the top 5 rows, how many edits and drafts, what was not read, and the next step for the user.

## Drafting rules for a new SKILL.md

- Frontmatter: `name` (lowercase, hyphens, matches the folder) and `description`. The description says what the skill does and when to use it, with 4-8 trigger phrases in the user's own words from the evidence.
- Body: a one-line purpose, a "When to use" section, inputs, then numbered steps in the imperative ("Open the report", not "The report should be opened").
- Keep it short: most skills fit in 2-6 KB. Move long reference tables to `references/` and point to them.
- Put the checks that catch the mistakes found in the evidence directly in the steps where they happen.
- Name the tools the steps use and what to do when a tool is missing.
- No sensitive data: placeholders and fictional examples only (Privacy, above).
- Mark every claim you could not verify as "verify before use".
- Tell the user how to add it: in the Claude app, Customize > Skills and upload the folder as a zip (or save it through a skill-creation flow); in Claude Code, copy the folder into a skills folder (`~/.claude/skills/` or the project's `.claude/skills/`), or into this plugin's `skills/` if they maintain it.

## Incremental mode

For repeat runs ("run it again", weekly, monthly):

1. Read the previous `register.md` and `00_log.md` in the output folder. If none exists, run a full harvest.
2. Read only what changed since the last run date: new or modified files, new chats, new connector items. Use dates and listings to find them.
3. Update counts on existing rows, add new rows, and mark rows whose problem has stopped appearing.
4. Re-check any draft or edit the user has since installed: did the pattern stop? Note it as working or still recurring.
5. Write a dated register (`register-<YYYY-MM-DD>.md`) and a short "what changed" list; never overwrite the previous one.

## Guardrails

- Read-only by default. Never edit an installed skill, plugin file or source. Never write outside the output folder the user named.
- Never send, post, share or upload anything on the user's behalf; drafts are for the user to review and add.
- Never act in a connected tool (no sending mail, no Salesforce writes, no calendar changes) during a harvest; read only, and only the tools the user named.
- Privacy rules above win any conflict with completeness. When unsure whether something is confidential, treat it as confidential.
- Every finding carries evidence; unknowns are stated as unknown, not guessed.
- If the sample is too thin to rank (fewer than about 10 signals), say so and ask for more sources or a longer window instead of padding the register.

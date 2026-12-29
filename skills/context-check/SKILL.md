---
name: context-check
description: Find what is filling the context window in this project and fix the biggest cause first. Run it with /sf-admin-toolkit:context-check.
disable-model-invocation: true
---

# Context check

Claude rereads its whole context on every message. A smaller context costs less and keeps instructions easier to follow. This check finds the largest avoidable cost and fixes one thing at a time.

This skill is started by hand, so its description takes no space in other sessions.

## 1. Get the real numbers

Ask the user to run `/context` and paste the result if you cannot see it. If skills look large, ask for `/skill-doctor` as well. Do not estimate when a measured number is available.

## 2. Look at what loads every time

Read only sizes first (`wc -l`, `wc -c`), then open the files that look too long.

| Look at | Healthy | If not |
|---|---|---|
| Project `CLAUDE.md` and `~/.claude/CLAUDE.md` | Under about 200 lines, each line useful in most sessions | Move procedures into a skill. Move rules for one folder into `.claude/rules/` with `paths:` frontmatter |
| `.claude/rules/*.md` without `paths:` | Only rules that apply everywhere | Add `paths:` |
| MCP servers | Only the ones this project uses | Turn the others off in `/mcp` |
| Skills | Each one is used | Turn off unused skills. Add `disable-model-invocation: true` to your own skills that you always start by hand |

## 3. Look at what this session added

| Sign | Fix |
|---|---|
| Full describes, long query results or logs in the chat | Send the next one to the `sf-org-reader` agent, or write it to a file and read the part you need |
| Two unrelated tasks in one session | `/clear` between tasks |
| One long task, and the early detail no longer matters | `/compact` with a focus, for example `/compact keep the target org, API names, decisions and open failures` |
| The same correction given twice | `/clear`, then start again with a better first prompt that includes the correction |
| The same background explained in every session | Put it in `CLAUDE.md`. For org facts, use sf-org-context |

## 4. Report and fix

Show one table, largest first: what it is, its measured size, the fix, and what would be lost. Mark any size you estimated.

Then offer the top fix and make it only after the user agrees. Show the diff for any change to `CLAUDE.md`. Never remove a safety rule, an approval step or a privacy rule to save space. Move one only if it still loads whenever it applies.

Ask the user to run `/context` in a new session to compare before and after.

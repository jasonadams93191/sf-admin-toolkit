# sf-admin-toolkit

A Claude Code plugin of skills for Salesforce admins and developers. It covers org safety rules, solution design, building SFDX source, validate-first deploys, proving a deploy worked, fixing defects with a reproduction, known metadata traps, security and performance review, test data seeds, LWC plus Apex bundles, org audits and generating a repo `CLAUDE.md` from an org, plus CaseCloud (AdvoLogix) reference for legal orgs.

Private: shared for personal use. Please do not redistribute.

## Install

In Claude Code:

```text
/plugin marketplace add <owner>/<repo>
/plugin install sf-admin-toolkit@sf-admin-toolkit
```

For a private repo, Claude Code must be able to read it with your GitHub sign-in (`gh auth login`). In the Claude desktop app you can also upload a zip of the plugin folder.

New to Claude Code or to this plugin? Work through the [Claude practice guide](docs/claude-practice-guide.md): prompting, context habits, using the skills and seven exercises.

## MCP servers it expects

| Server | Needed |
|---|---|
| Salesforce hosted MCP (Headless 360: discover, describe, dispatch) | Yes, the main path for org and record work |
| Local Salesforce DX MCP (`@salesforce/mcp`) and the `sf` CLI | Yes, for retrieve, deploy, tests and code analysis |
| API Context, Metadata | Optional, for metadata lookups |
| All Objects | Optional, for direct record CRUD and SOQL |

The full map is in `skills/sf-router/references/tools.md`.

## Skills

| Skill | Use it for |
|---|---|
| sf-router | Start here: picks the skill and tools |
| sf-guardrails | Org classification, production gates, silent failures |
| sf-design | Requirements into a solution spec |
| sf-build | Spec into SFDX metadata |
| sf-deploy | Validate first, deploy, destructive changes, data loads |
| sf-verify | Prove a deploy worked |
| sf-fix | Fix a defect with reproduction and proof |
| sf-metadata-traps | Known metadata, deploy and data-load traps |
| sf-best-practices | Design review |
| sf-security-performance-review | Apex, LWC and Visualforce review |
| sf-flow-review | Flow review with a checker script and a verdict |
| sf-access-audit | Why someone can or cannot see something; permission set audit |
| sf-soql | Plain-English question into a correct SOQL query |
| sf-impact-check | What breaks if you change or delete something |
| sf-user-lifecycle | Onboard, move and offboard users safely |
| sf-test-data-seed | Idempotent seed scripts for non-production orgs |
| sf-lwc-apex-bundle | LWC plus Apex controller bundles |
| sf-org-audit | Org health audit with evidence |
| sf-org-context | Repo CLAUDE.md from the org |
| sf-critic | Hostile-reader review of any deliverable |
| sf-casecloud | CaseCloud data model, help-site lookups, integrations and anti-patterns |
| context-check | Type `/sf-admin-toolkit:context-check` to find and fix what fills the context window |
| coach | Type `/sf-admin-toolkit:coach` for eight hands-on lessons, from prompting to verified deploys |
| skill-harvest | Reads your own folders, repos and chats to find what you keep doing (any domain) and drafts the skills you need |

`context-check` and `coach` run only when you type them, so they add nothing to other sessions.

Describe the task and Claude picks the skill from its description, or say "use sf-router to plan this change".

## Agent

| Agent | Use it for |
|---|---|
| sf-org-reader | Read-only org lookups in a separate context window. It returns a short table and its queries, so large describes stay out of your session |

The agent has no edit or MCP tools, but it does have a shell. Its read-only rule is an instruction, not a technical block, so sign it in only to orgs you are allowed to read.

## Use it in a Claude project

Adding this repository to a project does not load the plugin into cloud threads. Turn the plugin on for your claude.ai account at [claude.ai/customize/plugins](https://claude.ai/customize/plugins), then start a new thread.

## Notes

- MCP tool names change between server versions. The skills name the tool and give the `sf` CLI equivalent.
- Nothing in these skills deploys to production without a check-only validate and your typed confirmation naming the org.

## Keeping context small

Only skill descriptions load in every session. A `SKILL.md` loads when its skill runs, and a `references/` file loads only when a step needs it. When adding or editing a skill:

- Keep the description to one sentence on what it does plus the phrases that should trigger it, about 300 characters at most.
- Keep rules that always apply in `SKILL.md`, safety gates above all. Move steps that only some tasks need to `references/`, and say in `SKILL.md` exactly when to read them.
- Check the cost of the installed plugin with `claude plugin details sf-admin-toolkit@sf-admin-toolkit`.

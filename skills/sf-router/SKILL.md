---
name: sf-router
description: Start here for any multi-step Salesforce admin or developer task. Picks the skill and MCP tool, states the route in one line, and applies sf-guardrails before anything touches an org.
---

# Salesforce task router

Read this first on any task that touches a Salesforce org, SFDX source, a deploy or record data. Skip it for a quick question or a single lookup.

## How to route

1. Say the route in one line before working, for example: `Route: sf-fix -> sf-deploy -> sf-verify (target: <alias>, sandbox)`.
2. If the task reads or writes an org, load **sf-guardrails** first and classify the org. If the org runs CaseCloud (objects in the `advpm__` namespace), also load **sf-casecloud**.
3. Pick the skill from the table below. Chain skills in pipeline order; do not skip validate or verify.
4. Pick tools from `references/tools.md`. Use the Headless 360 server for org and record work and the local DX server for source, deploy and test work.
5. Keep bulk org output out of the main session. For a full describe, a large metadata query, a retrieve or several reads at once, use the `sf-org-reader` agent and work from its summary.
6. Check current Salesforce docs (release notes, the MCP guide tools, or a docs lookup) before answering anything version-, limit- or deprecation-shaped. Do not answer platform questions from memory.

## Skill map

| Task | Skill |
|---|---|
| Safety rules, org classification, production gates, silent failures | sf-guardrails |
| Requirements into a solution spec (objects, fields, flows, permissions) | sf-design |
| Spec into SFDX metadata source | sf-build |
| Validate and deploy, destructive changes, data loads | sf-deploy |
| Prove a deploy worked in the live org | sf-verify |
| Fix a reported defect with a reproduction and proof | sf-fix |
| Known metadata, deploy and data-load traps | sf-metadata-traps |
| Design review: tier check, Flow vs Apex, naming | sf-best-practices |
| Apex, LWC and Visualforce security and performance review | sf-security-performance-review |
| Review an existing flow before activating or handing over | sf-flow-review |
| Why a user can or cannot see something; permission set audit | sf-access-audit |
| Write, explain or speed up a SOQL query | sf-soql |
| What breaks if a field, value, flow or class is changed or deleted | sf-impact-check |
| Onboard, move or offboard a user | sf-user-lifecycle |
| Seed realistic test or demo data in a non-production org | sf-test-data-seed |
| LWC plus Apex controller bundle | sf-lwc-apex-bundle |
| Org health audit with evidence | sf-org-audit |
| Generate or refresh a repo CLAUDE.md from the org | sf-org-context |
| Hostile-reader review of any deliverable | sf-critic |
| CaseCloud (advpm__) data model, help-site lookups, integrations, org anti-patterns | sf-casecloud |
| Find what skills you need from your own work, any domain; improve existing skills | skill-harvest |

Two skills start only when the person types them. Suggest them, do not try to load them: `/sf-admin-toolkit:context-check` when a session is long, slow or repeating mistakes, and `/sf-admin-toolkit:coach` when they want to learn.

## Pipeline

```text
sf-design -> sf-best-practices (review) -> sf-build -> sf-deploy (validate, then deploy) -> sf-verify
sf-fix reproduces first, then hands its change to sf-deploy and sf-verify.
sf-critic reviews any document before it goes to someone else.
```

## Rules that always apply

| Rule | Detail |
|---|---|
| Classify before writing | Production, or anything that cannot be classified, gets production rules (sf-guardrails) |
| Validate first | Every production deploy is a check-only validate with named tests before the real deploy (sf-deploy) |
| Human confirmation | A production deploy, destructive change or bulk data change waits for the person to type a confirmation naming the target org |
| Read before write | Retrieve or describe before editing; never write metadata XML from memory |
| Prove it | "Done" means sf-verify passed in the target org, not that the deploy reported success |
| No real data in files | Seeds and examples use invented data; never copy record contents into source, docs or chat |

---
name: sf-org-context
description: Generate or refresh a Salesforce project's CLAUDE.md by introspecting the connected org, so every factual claim names the command or query that produced it. Use for "generate the org context", "build a CLAUDE.md for this org", "document this org", "the context file is stale", at project setup, after a sandbox refresh, or after a package install or upgrade.
---

> Tools: see the MCP tool map in sf-router (`references/tools.md`). Headless 360 is the main path for org and record work; the local DX server and the CLI handle retrieve, deploy and tests.

# Org context file

A project `CLAUDE.md` is loaded into every session. If it describes a remembered org instead of the real one, every session starts slightly wrong. This skill rebuilds the factual part of that file from the org itself, and keeps decisions in a separate section people maintain by hand.

## The rule

Every fact in the generated section carries the command that produced it. If a fact cannot be shown by running something, it goes in the human-maintained section or in the "unverified" list, never in the generated section.

## When to run

| Trigger | Reason |
| --- | --- |
| New project or new org | No context yet |
| Sandbox refresh | Configuration, users and data reset |
| Package install or upgrade | Namespaces, objects and automation change |
| Sessions keep producing wrong API names or missing fields | The file has drifted |
| Before handing the project to someone else | They need a file they can re-run |

Regenerating is cheap. When unsure, run it.

## Tools

| Need | Salesforce DX MCP server tool | CLI alternative |
| --- | --- | --- |
| Pick the org | `list_all_orgs` | `sf org list`, `sf org display --target-org <alias>` |
| Queries | `run_soql_query` (Tooling option where marked) | `sf data query [--use-tooling-api]` |
| Metadata | `retrieve_metadata` | `sf project retrieve start` |
| Describe | (server-dependent) | `sf sobject describe --sobject <Object>` |

Tool names may vary by server version. All steps are read-only; follow `sf-guardrails`.

For a large org, have the `sf-org-reader` agent run steps 2, 3, 5 and 6 and return only the lines that go in the file.

## Procedure

### 1. Name the source

```bash
sf org display --target-org <alias> --json
```

Record alias, org Id, instance, edition, sandbox or production, API version and the date. A context file that does not name its org is not trustworthy, because sandboxes drift apart.

### 2. Installed packages

```bash
sf package installed list --target-org <alias>
```

List each package with namespace and version. Then show whether it is used, not just installed:

```bash
sf data query --target-org <alias> --query "SELECT COUNT() FROM <ns>__<MainObject>__c"
```

Mark each one **in use** or **installed, unused**, with the query. An installed but empty package looks available, and people build toward it.

### 3. Object surface

```bash
sf sobject list --target-org <alias> --sobject custom
sf sobject describe --target-org <alias> --sobject <Object> --json
```

For objects the project touches, record field API names, types, relationships, record types and the restricted picklist values that code depends on. Always write full API names with namespace (`ns__Object__c`), because short names in the file become short names in generated code.

### 4. Retrieve the source

```bash
sf project retrieve start --target-org <alias> --manifest manifest/package.xml
```

Commit it. The file describes the org; the retrieved metadata is the org. The file says where the source lives.

### 5. Automation that runs without being asked

```sql
-- Tooling API
SELECT Name, TableEnumOrId, Status FROM ApexTrigger WHERE Status = 'Active'
SELECT EntityDefinition.QualifiedApiName, ValidationName, Active FROM ValidationRule WHERE Active = true
-- Standard API
SELECT ApiName, ProcessType, TriggerType, TriggerObjectOrEventLabel FROM FlowDefinitionView WHERE IsActive = true
```

Group by object. Call out managed-package triggers: they fire on operations the team did not write and cannot read.

### 6. Access model

```sql
SELECT Name, Label FROM PermissionSet WHERE IsOwnedByProfile = false AND NamespacePrefix = null
SELECT QualifiedApiName, InternalSharingModel FROM EntityDefinition WHERE QualifiedApiName IN ('<Object>', '<Object2>')
```

Record the permission sets the project's features rely on and the sharing model of the objects it touches.

### 7. Traps, with reproductions

For every behaviour the team believes is broken or blocked, write the command that shows it, not the belief. A trap without a reproduction is folklore.

Watch for changes that report success but do nothing. A common case: a metadata deploy meant to switch a managed package setting returns success and the behaviour is unchanged. Record the query that shows the real state so nobody trusts the deploy result again. See `sf-metadata-traps` for known patterns.

### 8. Write the file

Two parts, visibly separated:

```markdown
# <Project> — Claude context

<!-- GENERATED: do not edit by hand. Regenerate with the sf-org-context skill. -->
Source org: <alias> (<org Id>, <sandbox/production>), API <version>, generated <YYYY-MM-DD>

## Packages
| Namespace | Version | Status | Evidence |
| ns | 2.14 | in use (1,204 rows) | `SELECT COUNT() FROM ns__Thing__c` |

## Objects in scope
...each line ends with the command in backticks...

## Automation by object
## Access model
## Traps (each with its reproduction command)
## Unverified
- <claim> — not checked because <reason>
<!-- END GENERATED -->

## Team conventions (maintained by hand)
Naming rules, branch and PR process, definition of done, deploy path, who to ask.

# Compact instructions
When compacting, keep the target org and its type, exact API names, decisions made, deploy and validate Ids, and open failures. Drop raw query and describe output.
```

Keep the whole file under about 200 lines; long files use up context and weaken adherence. Move path-specific detail into `.claude/rules/` files with `paths` frontmatter so it loads only for matching files.

On refresh, replace the generated block only. Never touch the hand-maintained section, and show the user a diff of the generated block before saving.

## Output checklist

- [ ] Source org, org Id, API version and date at the top
- [ ] Every package with namespace, version and in-use status, each with its query
- [ ] Full namespaced API names everywhere
- [ ] Active triggers, record-triggered flows and validation rules listed by object
- [ ] Every trap has a reproduction command
- [ ] Generated and hand-maintained sections clearly separated
- [ ] Anything not checked is listed under "Unverified", not left out
- [ ] Under about 200 lines
- [ ] No record data, credentials, tokens or personal data in the file

The "Unverified" list is the most important part. A file that silently skips what it could not check reads as complete when it is not.

## Why generate instead of writing it by hand

Notes written from memory carry the writer's assumptions and an unknown expiry date. A generated file can be re-run by anyone, and a disagreement between the file and the org is settled by running the command again.

Related skills: `sf-guardrails`, `sf-org-audit` (deeper review of the same org), `sf-metadata-traps`, `sf-test-data-seed` (record seed version in the file), `sf-router`.

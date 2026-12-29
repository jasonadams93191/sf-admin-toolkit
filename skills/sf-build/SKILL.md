---
name: sf-build
description: Generate SFDX metadata source (objects, fields, layouts, pages, flows, permission sets, sharing) from an approved solution-spec.yaml. Use for "build the spec", "generate the metadata", "build it out".
---

> Tools: MCP and CLI map in sf-router `references/tools.md`.

# Build SFDX source from an approved spec

Turn an approved `solution-spec.yaml` (from `sf-design`) into deployable source. Source is generated from the spec, never improvised, so the build can be re-run. This skill writes files only; it never deploys. Deployment belongs to `sf-deploy`, and proof that the deploy worked belongs to `sf-verify`.

Read `sf-guardrails` before any org call and `sf-metadata-traps` before generating a type you have not built recently.

## When to use

- "Build the spec" / "generate the metadata" / "turn the spec into source"
- After `sf-design` produced a spec that has been explicitly approved

## Workflow

### 1. Check the inputs; refuse on any failure

- The spec version you are building is approved (`status.approved` with who and when). No approval, no build.
- The `sf-verify` reality check is attached and every element reads verified or to-be-built.
- The spec passes its validity rules (see `sf-design` references): real Metadata API types; `description`, `requirements`, `owner` on every resource; every `sensitive: true` field has field permissions; `justification` on new objects and Apex; namespace and naming consistent; no open question blocks a resource in scope; `targetOrg` resolves.
- Any rule or fact you were handed about the org (from notes, memory or a previous session) carries a source and check time, or is re-checked live before you build on it.

Report the failed rule and stop. Never build a partial spec.

### 2. Retrieve, transform, redeploy. Never blanket-deploy existing metadata

This is the rule that protects other people's work in the org.

For any component that already exists in the target (Layout, FlexiPage, Profile, PermissionSet, PermissionSetGroup, CustomObject, StandardValueSet, RecordType, GlobalValueSet, CustomApplication):

1. **Retrieve** the current version from the org this session (`retrieve_metadata` on the Salesforce DX MCP server, or `sf project retrieve start -m <Type>:<Name>`).
2. **Diff** it against the repo copy. The repo often lags the org; edit the org copy, never a stale repo copy.
3. **Transform**: add or change only what the spec calls for.
4. **Write** the merged file to source and keep the retrieved original beside the change for review.

Rules that follow from this:

- A deploy of a whole Layout, Profile, PermissionSet or object file replaces the whole component. A file holding only the new lines removes every grant or setting it leaves out.
- A retrieved permission set may not hold every grant the org has (only enabled field permissions are returned, required fields are omitted, View All Fields suppresses per-field rows). Compare grant counts before and after; stop on any drop.
- List every grant dropped because its target is absent in the org in the build report.
- When retiring or renaming a value (picklist value, status), search the **retrieved org copy** for the literal: formulas, validation rules, flows, Apex, reports and list views can all reference it.
- Fresh metadata the spec adds (a new field, flow or permission set) can be generated whole.
- Before any bulk delete or cleanup, export or list every target to a file and confirm each one.

**Managed-package components.** Never rename, delete or modify a packaged field or object. Extend with your own fields. Edit only subscriber-editable parts (layouts, picklist values on unrestricted fields, record-type assignments) via retrieve-transform.

**Ported components** (from another org): read `references/ported-components.md` first. A picklist value, record type or field that exists only in the source org is a build error.

### 3. Generate in dependency order

```text
CustomObject → CustomField → GlobalValueSet/StandardValueSet → RecordType → ValidationRule
  → Layout → FlexiPage → CustomTab → CustomApplication
  → PermissionSet (object, then field, class, tab access) → PermissionSetGroup
  → SharingRules → Flow → ApexClass/Trigger → LWC
```

Fields and their FLS ship in their own package ahead of the code that reads them (see `sf-deploy`).

**Do not write XML from memory.** Hallucinated element names are the main failure here. Start from a retrieved example of the same type in the same org at the same API version, or from the Metadata API reference. Keep `apiVersion` as retrieved, per file; before raising it, validate at both versions.

**Package scoping.** Build an explicit `package.xml` that names every member. Never deploy a folder path you have not listed: a source directory pointed at an object folder pulls in every decomposed child. Manifest `<version>` matches `sourceApiVersion` in `sfdx-project.json`.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Package xmlns="http://soap.sforce.com/2006/04/metadata">
    <types>
        <members>My_Object__c.My_Field__c</members>
        <name>CustomField</name>
    </types>
    <types>
        <members>My_Feature_User</members>
        <name>PermissionSet</name>
    </types>
    <version>62.0</version>
</Package>
```

### 4. Type-specific generation rules

| Type | Rule |
|---|---|
| CustomField | Check the org for an existing field with the same purpose (labels, help text, row counts) before generating; write `whyNotExisting` when one is close. Long text fields share a per-object character budget; sum existing ones first |
| Picklist / RecordType | Add each new value to every record type's list in the same package; URL-encode `&` as `%26` in record-type picklist values; dedupe case-insensitively when merging value sets |
| Flow | Deliver as Draft; list the flows it replaces. Developer names unique across the whole flow. Store any Get Records that can return nothing in variables with `assignNullValuesIfNoRecordsFound` true. Set "only when updated to meet the condition" on any entry that creates records or sends email. Fault paths on every action |
| FlexiPage / Layout | Retrieve fresh and overlay only additions; check `LastModifiedDate` right before deploy because App Builder saves leave no deploy record. Dynamic Forms pages show `fieldInstance` items, not the layout |
| PermissionSet | Derive field permissions from the spec field list; never hand-maintain. Include class access for every Apex controller shipped, and tab settings for every new tab |
| Apex | Bulkified, `with sharing` by default (justify `without sharing` in a header comment), `WITH USER_MODE` or `AccessLevel.USER_MODE` for user-facing reads, no hard-coded Ids or credentials. Names 40 characters or fewer; no reserved words as identifiers |
| Trigger bypass | A checkbox on a hierarchy custom setting or custom permission, never a new trigger |
| Description | Every generated element gets a filled `<description>` stating purpose and consumer (255 characters max where the type caps it). Empty descriptions fail the build |

Use the Salesforce DX MCP server where it helps: `guide_lwc_development`, `guide_lwc_best_practices`, `explore_lbc_components` for LWC; `run_code_analyzer` on generated Apex and LWC. Tool names may vary by server version. For a paired LWC and Apex controller, follow `sf-lwc-apex-bundle`.

### 5. Derive FLS from the spec

Every `sensitive: true` field and every field the code reads or writes appears in a permission set's `fieldPermissions`. Generate those entries from the spec, then cross-check: enumerate sensitive fields, confirm each has an entry, report the count. A sensitive field without FLS fails the build.

### 6. Tests and logic moved between tools

Read `references/tests-and-logic-moves.md` before writing Apex tests, moving logic from a flow to Apex, or inserting into an object with a unique key. See `sf-test-data-seed` for seeding data and `sf-metadata-traps` for compile traps that static analysis misses.

### 7. Parallel builders (large specs)

Before splitting a build across subagents, read `references/parallel-builders.md`. Builders never invent names, commit or deploy.

### 8. Report

```text
Build complete — <feature> spec v<n> (approved by <who>, <when>)
Source written to : <path>
Generated         : CustomObject N (new M, extended K) · CustomField N (sensitive P)
                    PermissionSet N · Flow N (Draft N) · Layout/FlexiPage N (all overlays)
Described         : N/N elements have a description
Sensitive FLS     : P/P fields have explicit FLS          [PASS/FAIL]
Destructive ops   : N  [none / listed below — requires explicit approval]
Dropped grants    : <permission set> — <grant> — <missing target>
Not built         : <resource> — <reason>
Change needed     : <requirement> — <reason>   (goes back to sf-design)
```

Any `op: remove` produces `destructiveChanges.xml`; list it prominently and never suppress it. Then offer `sf-deploy` to validate against the target org.

## Hard rules

- No build without an approved spec version.
- Never blanket-deploy existing metadata; retrieve, transform, redeploy. Never hand-edit a file you have not retrieved this session.
- Never edit or deploy a permission set, profile or object from a partial file.
- Never generate a field or object that already exists, checked by name and by purpose.
- Never invent an API name; every name traces to the spec's naming rules.
- No credentials or record data in source.
- Build only what the spec contains. If the spec is wrong, send it back to `sf-design`.
- Before reporting a record page done, open one record and compare what renders with the object's fields.

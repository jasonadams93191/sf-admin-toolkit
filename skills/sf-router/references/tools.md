# MCP tool map

Server and tool names vary by version and by how each server was added. Match on the tool name, not the server label. If a tool is missing, use the `sf` CLI equivalent.

## Servers and when to use them

| Server (typical label) | Use it for | Required |
|---|---|---|
| Salesforce hosted MCP, Headless 360 (`discover`, `describe`, `dispatch`, `dispatch_readonly`) | Primary path for org reads and record work: find the right action or object (`discover`), read its shape (`describe`), then run it (`dispatch_readonly` for reads, `dispatch` for writes) | Yes |
| Local Salesforce DX MCP (`@salesforce/mcp`, often labelled "salesforce") | Source and deploy work: `list_all_orgs`, `get_username`, `retrieve_metadata`, `deploy_metadata`, `run_apex_test`, `run_soql_query` (Tooling API option), `run_code_analyzer`, `scan_apex_class_for_antipatterns`, LWC `guide_*` and `create_lwc_jest_tests` | Yes for build, deploy, verify, fix |
| API Context (`search_metadata_types`, `get_metadata_type_context`, `get_metadata_type_fields`, `get_data_and_tooling_api_context`) | Look up a metadata type's XML shape or an API's fields before writing source | Optional |
| Metadata (`execute_metadata_action`) | Metadata lookups and small metadata actions; treat any write as a deploy and apply sf-deploy rules | Optional |
| All Objects (`soqlQuery`, `find`, `getObjectSchema`, `createSobjectRecord`, `updateSobjectRecord`, `getRelatedRecords`) | Direct record CRUD and SOQL when Headless 360 does not expose what you need | Optional |

Data Cloud servers are not used by this plugin.

## Rules for tool use

- Reads first. Use `dispatch_readonly` or a query before any `dispatch` or record write.
- Writes to records in production follow sf-guardrails: say what will change, how many rows, and wait for the person's typed confirmation naming the org.
- Deploys go through sf-deploy. If a deploy tool cannot run a check-only validate with named tests, use the CLI:

```bash
sf project deploy validate --manifest manifest/package.xml --target-org <alias> --test-level RunSpecifiedTests --tests MyClassTest
sf project deploy quick --job-id <validate job id> --target-org <alias>
```

- Classify the org from `list_all_orgs` or `sf org list --json` plus a query of `Organization` (`IsSandbox`, `OrganizationType`), never from the alias name.

## CLI fallbacks

| Need | CLI |
|---|---|
| List and classify orgs | `sf org list --json` |
| Query (data or Tooling) | `sf data query --query "<soql>" [--use-tooling-api] --target-org <alias>` |
| Retrieve | `sf project retrieve start --manifest manifest/package.xml --target-org <alias>` |
| Run tests | `sf apex run test --tests MyClassTest --target-org <alias> --result-format human --code-coverage` |
| Anonymous Apex | `sf apex run --file scripts/seed.apex --target-org <alias>` |
| Static analysis | `sf code-analyzer run --target force-app` |

# Ported components

**Ported components** (from another org): check every picklist literal, record type, field and entry point they read against the target org's describe before validating. A value that exists only in the source org is a build error. For dependency closure, query `MetadataComponentDependency` (Tooling API) from each component's own Id (`MetadataComponentId = '<Id>'`) and repeat for each returned component; it does not cover reports and is limited to 2,000 rows per query.

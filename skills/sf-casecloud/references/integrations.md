# Integrations into CaseCloud orgs

### Check first (read-only)

| Check | Query or step | What it decides |
| --- | --- | --- |
| User licenses | `SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense WHERE Status = 'Active'` | Platform-only staff means no Lead. Spare Salesforce Integration licenses can back an API-only integration user for inbound writes |
| Person Accounts | `SELECT COUNT() FROM RecordType WHERE SobjectType = 'Account' AND IsPersonType = true` | If greater than 0, clients are likely Person Accounts; keys go on Account |
| Intake object | `SELECT QualifiedApiName FROM EntityDefinition WHERE QualifiedApiName LIKE '%Intake%'` | Which intake object the firm uses (managed or its own) |
| Existing integration fields | Describe Account and the intake object for external Ids, source-system Ids, UTM or click-Id fields, lead source | Reuse before you create |

### Rules

| Rule | Why |
| --- | --- |
| Native marketing-platform connectors often create only Leads or Contacts. The HubSpot Salesforce connector, for example, cannot create Person Accounts, and a business Contact cannot be turned into a Person Account in place | A no-Lead, Person Account org needs a custom create path |
| Use a relay with upserts: the source system's webhook goes to a small relay that upserts the Person Account on an Account external Id and upserts the intake record (with its client lookup) on an external Id holding the source system's stable event key, in one composite REST call | Both upserts make a replayed webhook update instead of duplicating. Upserting only the Account still creates a new intake record, and reruns intake automation, on every replay |
| Authenticate the relay with an External Client App (client credentials flow) running as a dedicated API-only integration user | Salesforce steers new integrations to External Client Apps rather than new Connected Apps |
| Write back to the source system from a record-triggered flow (async path) with an HTTP callout through a Named Credential and External Credential that hold the vendor token | Declarative, and the token never sits in source or in a flow |
| Writeback runs as the user whose save fired the flow. A Salesforce Integration (API-only) license cannot use an External Credential principal, so if the design needs writeback, that user needs a Platform or full license with access to the principal. Prove one webhook-triggered callout as that user before recommending the design | Otherwise the callout fails at runtime with a permissions error |
| Do not sync marketing-platform deals into the org | They create Opportunities, which CaseCloud orgs do not use for matters |
| Re-verify vendor tiers, limits and connector behavior on the vendor's own site before quoting them. For example, HubSpot workflow webhooks and custom code actions require a higher Operations or Data Hub tier, while a private-app webhook subscription works on any paid tier | Vendor packaging changes often |

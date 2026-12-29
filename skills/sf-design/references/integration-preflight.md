# Integration preflight

| Check | How | Stop if |
|---|---|---|
| User licences | `SELECT Name, TotalLicenses, UsedLicenses FROM UserLicense WHERE Status='Active'` | The pattern needs an object the licence lacks (Platform licences have no Lead) |
| Lead use and Person Accounts | Person Account record types; whether users work Leads at all | The pattern creates or converts Leads in an org that does not use them |
| Existing integration fields | Describe target objects for the vendor's Ids | You are about to create a field that exists |
| Auth pattern | Inbound: External Client App (or Connected App where ECAs are not available). Outbound: Named Credential + External Credential | The design uses username-password flow or hard-coded secrets |
| Callout user licence | The user who runs the callout can use the External Credential principal | The callout runs as an API-only integration user: price a Platform licence instead |
| Validation rules on every written object | Read active rules and the companion fields they require | The integration writes a guarded value without its companion fields (a partial-success DML drops the row silently) |
| Direction of each record type | Ask which system originates each record (payments, invoices, contacts) | Direction is assumed from a code comment; mark it UNCONFIRMED until answered |
| Vendor-side permissions and tier | The integration account can see the objects and create API keys; the vendor feature is in the customer's tier | It cannot: ask for the access before creating any key or token |
| Native connector behaviour | Vendor docs: which Salesforce objects it can create | It only creates objects the org does not use |

Record the results under `integrations:` with the time each check ran.

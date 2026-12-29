/**
 * Demo data seed v1
 *
 * Purpose: populate the sales and service dashboards with a realistic
 *          pipeline and case mix.
 *
 * What this script does:
 * - Upserts 10 Accounts, 20 Contacts, 30 Opportunities and 25 Cases
 * - Spreads dates over the last 9 months and owners over the users listed below
 * - Keys every record on Seed_Key__c (Text, External ID, Unique) = 'SEED-...'
 *
 * What this script does NOT do (and why):
 * - <e.g. "does not create Quotes; the Quote sync flow needs a price book entry">
 *
 * Validation rules and automation checked (date, how):
 * - <Object>.<RuleName>: fires when <condition>; avoided by <choice>
 *
 * Idempotency: yes. Re-running rewrites the same values; counts do not change.
 * How to run: sf apex run --file scripts/apex/seed_demo.apex --target-org <alias>
 * Cleanup:    assets/cleanup-seed.apex
 * Last updated: <YYYY-MM-DD>
 */

// ---------------------------------------------------------------------------
// 0. Org guard: sandbox, scratch or Developer Edition only
// ---------------------------------------------------------------------------
Organization org = [SELECT IsSandbox, OrganizationType, TrialExpirationDate FROM Organization LIMIT 1];
Boolean allowed = org.IsSandbox
    || org.OrganizationType == 'Developer Edition'
    || org.TrialExpirationDate != null; // scratch and trial orgs expire; paid production orgs do not
System.assert(allowed, 'Seed aborted: this looks like a production org.');

// ---------------------------------------------------------------------------
// 1. Lookups: fail fast if anything required is missing
// ---------------------------------------------------------------------------
List<User> owners = [
    SELECT Id FROM User
    WHERE IsActive = true AND Username IN :new List<String>{
        '<demo.user1@example.com.sandbox>',
        '<demo.user2@example.com.sandbox>'
    }
];
if (owners.isEmpty()) {
    owners = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
    System.debug('WARN: demo owners not found; using the running user.');
}

// Record types (optional). Leave the map empty if the object has none.
Map<String, Id> oppRt = new Map<String, Id>();
for (RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Opportunity' AND IsActive = true]) {
    oppRt.put(rt.DeveloperName, rt.Id);
}

// ---------------------------------------------------------------------------
// 2. Data definitions (deterministic, no random values)
// ---------------------------------------------------------------------------
List<String> industries = new List<String>{ 'Technology', 'Manufacturing', 'Healthcare', 'Retail', 'Finance' };
List<String> stages     = new List<String>{ 'Prospecting', 'Qualification', 'Needs Analysis', 'Proposal/Price Quote', 'Negotiation/Review', 'Closed Won', 'Closed Lost' };
List<String> caseStatus = new List<String>{ 'New', 'Working', 'Escalated', 'Closed' };
List<String> caseOrigin = new List<String>{ 'Phone', 'Email', 'Web' };
// Confirm these picklist values exist and are active in the target org before running.

Integer failed = 0;

// ---------------------------------------------------------------------------
// 3. Accounts
// ---------------------------------------------------------------------------
List<Account> accounts = new List<Account>();
for (Integer i = 1; i <= 10; i++) {
    String key = 'SEED-ACC-' + String.valueOf(i).leftPad(3, '0');
    accounts.add(new Account(
        Seed_Key__c   = key,
        Name          = 'SEED - Sample Company ' + i,
        Industry      = industries[Math.mod(i, industries.size())],
        AnnualRevenue = 500000 * i,
        OwnerId       = owners[Math.mod(i, owners.size())].Id
    ));
}
failed += logResults(Database.upsert(accounts, Account.Seed_Key__c, false), 'Account');

// ---------------------------------------------------------------------------
// 4. Contacts (two per account, parent referenced by external Id)
// ---------------------------------------------------------------------------
List<Contact> contacts = new List<Contact>();
for (Integer i = 1; i <= 20; i++) {
    Integer acc = Math.mod(i - 1, 10) + 1;
    contacts.add(new Contact(
        Seed_Key__c = 'SEED-CON-' + String.valueOf(i).leftPad(3, '0'),
        FirstName   = 'Sample',
        LastName    = 'Contact ' + i,
        Email       = 'sample.contact' + i + '@example.com',
        Phone       = '555-01' + String.valueOf(Math.mod(i, 100)).leftPad(2, '0'),
        Account     = new Account(Seed_Key__c = 'SEED-ACC-' + String.valueOf(acc).leftPad(3, '0'))
    ));
}
failed += logResults(Database.upsert(contacts, Contact.Seed_Key__c, false), 'Contact');

// ---------------------------------------------------------------------------
// 5. Opportunities (pipeline spread over 9 months)
// ---------------------------------------------------------------------------
List<Opportunity> opps = new List<Opportunity>();
for (Integer i = 1; i <= 30; i++) {
    Integer acc = Math.mod(i - 1, 10) + 1;
    String stage = stages[Math.mod(i, stages.size())];
    Opportunity o = new Opportunity(
        Seed_Key__c = 'SEED-OPP-' + String.valueOf(i).leftPad(3, '0'),
        Name        = 'SEED - Opportunity ' + i,
        StageName   = stage,
        CloseDate   = stage.startsWith('Closed') ? Date.today().addDays(-9 * i) : Date.today().addDays(5 * i),
        Amount      = 10000 + 2500 * Math.mod(i * 7, 40),
        OwnerId     = owners[Math.mod(i, owners.size())].Id,
        Account     = new Account(Seed_Key__c = 'SEED-ACC-' + String.valueOf(acc).leftPad(3, '0'))
    );
    if (oppRt.containsKey('<Default_RT>')) { o.RecordTypeId = oppRt.get('<Default_RT>'); }
    opps.add(o);
}
failed += logResults(Database.upsert(opps, Opportunity.Seed_Key__c, false), 'Opportunity');

// ---------------------------------------------------------------------------
// 6. Cases
// ---------------------------------------------------------------------------
List<Case> cases = new List<Case>();
for (Integer i = 1; i <= 25; i++) {
    Integer acc = Math.mod(i - 1, 10) + 1;
    cases.add(new Case(
        Seed_Key__c = 'SEED-CAS-' + String.valueOf(i).leftPad(3, '0'),
        Subject     = 'SEED - Sample case ' + i,
        Status      = caseStatus[Math.mod(i, caseStatus.size())],
        Origin      = caseOrigin[Math.mod(i, caseOrigin.size())],
        Priority    = Math.mod(i, 5) == 0 ? 'High' : 'Medium',
        Account     = new Account(Seed_Key__c = 'SEED-ACC-' + String.valueOf(acc).leftPad(3, '0'))
    ));
}
failed += logResults(Database.upsert(cases, Case.Seed_Key__c, false), 'Case');

// ---------------------------------------------------------------------------
// 7. Summary
// ---------------------------------------------------------------------------
System.debug('Seed complete. Accounts=' + accounts.size() + ' Contacts=' + contacts.size()
    + ' Opportunities=' + opps.size() + ' Cases=' + cases.size() + ' Failed rows=' + failed);

// ---------------------------------------------------------------------------
// Helper: logs failures, returns the failed-row count
// ---------------------------------------------------------------------------
Integer logResults(List<Database.UpsertResult> results, String label) {
    Integer created = 0, updated = 0, bad = 0;
    for (Database.UpsertResult r : results) {
        if (!r.isSuccess()) { bad++; System.debug(label + ' FAILED: ' + r.getErrors()); }
        else if (r.isCreated()) { created++; }
        else { updated++; }
    }
    System.debug(label + ': created=' + created + ' updated=' + updated + ' failed=' + bad);
    return bad;
}

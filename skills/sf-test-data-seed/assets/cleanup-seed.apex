/**
 * Demo data seed cleanup v1
 *
 * Deletes only records whose Seed_Key__c starts with 'SEED-', children first.
 * Same org guard as the seed. Never deletes unmarked records.
 *
 * Dry run first: set DRY_RUN = true, run, read the counts, then set false.
 * How to run: sf apex run --file scripts/apex/cleanup_seed.apex --target-org <alias>
 */

Boolean DRY_RUN = true;

Organization org = [SELECT IsSandbox, OrganizationType, TrialExpirationDate FROM Organization LIMIT 1];
Boolean allowed = org.IsSandbox
    || org.OrganizationType == 'Developer Edition'
    || org.TrialExpirationDate != null;
System.assert(allowed, 'Cleanup aborted: this looks like a production org.');

String marker = 'SEED-%';

// Child-first order avoids lookup and master-detail delete errors.
List<Case>        cases    = [SELECT Id FROM Case        WHERE Seed_Key__c LIKE :marker LIMIT 10000];
List<Opportunity> opps     = [SELECT Id FROM Opportunity WHERE Seed_Key__c LIKE :marker LIMIT 10000];
List<Contact>     contacts = [SELECT Id FROM Contact     WHERE Seed_Key__c LIKE :marker LIMIT 10000];
List<Account>     accounts = [SELECT Id FROM Account     WHERE Seed_Key__c LIKE :marker LIMIT 10000];

System.debug('Found: Cases=' + cases.size() + ' Opportunities=' + opps.size()
    + ' Contacts=' + contacts.size() + ' Accounts=' + accounts.size());

// Deleting an Account cascades to its Contacts, Opportunities and Cases.
// Stop if any unmarked child hangs off a seeded Account.
Integer unmarked = [SELECT COUNT() FROM Contact WHERE AccountId IN :accounts AND (Seed_Key__c = null OR (NOT Seed_Key__c LIKE :marker))]
    + [SELECT COUNT() FROM Opportunity WHERE AccountId IN :accounts AND (Seed_Key__c = null OR (NOT Seed_Key__c LIKE :marker))]
    + [SELECT COUNT() FROM Case WHERE AccountId IN :accounts AND (Seed_Key__c = null OR (NOT Seed_Key__c LIKE :marker))];
System.assert(unmarked == 0, 'Cleanup aborted: ' + unmarked + ' unmarked child records sit under seeded Accounts. Review them first.');

if (DRY_RUN) {
    System.debug('DRY_RUN: nothing deleted.');
} else {
    List<List<SObject>> batches = new List<List<SObject>>{ cases, opps, contacts, accounts };
    for (List<SObject> batch : batches) {
        if (batch.isEmpty()) { continue; }
        Database.DeleteResult[] res = Database.delete(batch, false);
        Integer bad = 0;
        for (Database.DeleteResult r : res) {
            if (!r.isSuccess()) { bad++; System.debug('Delete failed ' + r.getId() + ': ' + r.getErrors()); }
        }
        System.debug(batch.getSObjectType() + ': deleted=' + (res.size() - bad) + ' failed=' + bad);
    }
    // Optional: purge from the Recycle Bin so a reseed starts clean.
    // Database.emptyRecycleBin(accounts);
}

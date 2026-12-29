/* =====================================================================
   Idempotent seed patterns: reference snippets, not a runnable script.
   Every snippet assumes the org guard from seed-skeleton.apex ran first.
   ===================================================================== */


/* --- Pattern 1: Upsert by external Id (preferred) --------------------
   Needs Seed_Key__c (Text, External ID, Unique) on the object.
   Re-running rewrites identical values; nothing is duplicated.
   ------------------------------------------------------------------- */
List<Account> accts = new List<Account>();
for (Integer i = 1; i <= 5; i++) {
    accts.add(new Account(Seed_Key__c = 'SEED-ACC-' + i, Name = 'SEED - Company ' + i));
}
Database.upsert(accts, Account.Seed_Key__c, false);

// Children can reference the parent by its external Id; no Id lookup needed.
insert new Contact(
    LastName = 'Example',
    Account  = new Account(Seed_Key__c = 'SEED-ACC-1')
); // use upsert on Contact.Seed_Key__c in real scripts


/* --- Pattern 2: Query, then insert only what is missing --------------
   Use when you cannot add an external Id field. Match on a
   deterministic, filterable value such as Name.
   ------------------------------------------------------------------- */
Set<String> wanted = new Set<String>{ 'SEED - Company 1', 'SEED - Company 2' };
Set<String> present = new Set<String>();
for (Account a : [SELECT Name FROM Account WHERE Name IN :wanted]) { present.add(a.Name); }
List<Account> toInsert = new List<Account>();
for (String n : wanted) {
    if (!present.contains(n)) { toInsert.add(new Account(Name = n)); }
}
if (!toInsert.isEmpty()) { insert toInsert; }


/* --- Pattern 3: Enrich existing seed records with a dirty flag -------
   Writes only when a value changes, so a second run is a no-op.
   Scope by marker; never by a broad filter.
   ------------------------------------------------------------------- */
List<Account> updates = new List<Account>();
for (Account a : [SELECT Id, Industry, Rating FROM Account WHERE Seed_Key__c LIKE 'SEED-%']) {
    Boolean dirty = false;
    Account u = new Account(Id = a.Id);           // minimal update payload
    if (a.Industry == null) { u.Industry = 'Technology'; dirty = true; }
    if (a.Rating == null)   { u.Rating = 'Warm'; dirty = true; }
    if (dirty) { updates.add(u); }
}
if (!updates.isEmpty()) { Database.update(updates, false); }


/* --- Pattern 4: Spread dates and owners so charts look real ----------
   Deterministic modulo spread; same result on every run.
   ------------------------------------------------------------------- */
List<Id> ownerIds = new List<Id>{ UserInfo.getUserId() /* add demo users */ };
List<Opportunity> spread = new List<Opportunity>();
Integer i = 0;
for (Opportunity o : [SELECT Id FROM Opportunity WHERE Seed_Key__c LIKE 'SEED-%' ORDER BY Seed_Key__c]) {
    spread.add(new Opportunity(
        Id        = o.Id,
        OwnerId   = ownerIds[Math.mod(i, ownerIds.size())],
        CloseDate = Date.today().addDays(-Math.mod(i * 11, 270))   // up to 9 months back
    ));
    i++;
}
if (!spread.isEmpty()) { Database.update(spread, false); }


/* --- Pattern 5: Partial success with failure logging -----------------
   allOrNone = false so one bad row does not roll back the rest.
   ------------------------------------------------------------------- */
List<Case> cs = new List<Case>{ new Case(Subject = 'SEED - Example', Status = 'New', Origin = 'Web') };
Database.SaveResult[] res = Database.insert(cs, false);
for (Integer j = 0; j < res.size(); j++) {
    if (!res[j].isSuccess()) { System.debug('Row ' + j + ' failed: ' + res[j].getErrors()); }
}


/* --- Anti-pattern: do not do this ------------------------------------
   Adding Test.isRunningTest() or a hard-coded username check to a trigger
   or flow so the seed can get past it. The bypass outlives the seed and
   surprises the next developer. Change the seed data instead, or use the
   org's existing, documented bypass permission if one exists.
   ------------------------------------------------------------------- */

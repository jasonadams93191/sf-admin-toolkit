# Apex compile and runtime traps that static analysis misses

Code Analyzer (PMD) and linters pass every row below; the validate or runtime catches them. Validate early.

| Trap | What happens | Rule |
|---|---|---|
| Reserved words as identifiers (`on`, `like`, `rollback`, `any`, `limit`, `select`, `when`, `trigger`, `from`, `inner`, `bulk`) | Compile error | Avoid them in variable, method and alias names |
| SOQL aliases `first` / `last` | Compile error | Use other aliases; aliases only in aggregate queries |
| Class or test class names over 40 characters | Validate fails at compile with 0 tests run | Lint names before validate |
| Local variable with the same name as a class constant in any case | Apex is case-insensitive; the local shadows the constant | Never reuse a constant's name; suffix Id locals with `Id` |
| `Integer.longValue()` or `Long.valueOf(Integer)` | No such method | Assign directly (`Long n = i;`) |
| `Database.Batchable<SObject>` with a typed `execute` list | Does not implement the interface | Declare `execute(Database.BatchableContext bc, List<SObject> scope)` and cast inside |
| `@TestVisible` private member read from another class | "Variable is not visible" | `@TestVisible` opens it to tests only; make shared constants public |
| Compound Address field used as a String | Compile error | Read component fields (`City__s`, `StateCode__s`, `Street__s`) |
| `UserRecordAccess` query without `RecordId` | Compile error | `SELECT RecordId, HasEditAccess FROM UserRecordAccess WHERE UserId = :u AND RecordId = :id` |
| A long text field in a SOQL `WHERE` | Compile error | Filter in Apex or on a flag field |
| Inline `WITH USER_MODE` combined with certain bind patterns | Reported compile errors such as "Variable does not exist" in some contexts | Use `Database.queryWithBinds(query, binds, AccessLevel.USER_MODE)` |
| Raising `apiVersion` on existing classes | Behaviour and compile rules change between versions | Validate at both versions before raising |
| A helper reads a field the calling query did not select | "SObject row was retrieved via SOQL without querying the requested field" only on some paths | Check every field a helper reads against each SELECT that feeds it |
| `System.assertEquals` / `Assert.areEqual` with a null message | Throws even when values match | Use literal messages or `String.valueOf(...)` |
| `AuraHandledException` with a message | `getMessage()` returns "Script-thrown exception" | Also call `setMessage()` with the same text |
| A blank currency field on some managed objects | Reads 0, not null | Treat null-or-0 as blank where the field behaves this way |
| Trigger handler diffing old and new multi-select values that loads lookups for new values only | Removed values do nothing | Load lookups for the union of old and new |
| Scripted text edits of Apex (appending after a `//` comment, or to a one-line block) | Comma or brace ends up inside the comment | Put comments on their own line; compile before reporting |
| Anonymous Apex with `AccessLevel.SYSTEM_MODE` | Rejected in anonymous execution | Use plain DML in anonymous scripts |
| Anonymous Apex referencing a field the running user has no FLS on | "Variable does not exist"; dynamic SOQL fails "No such column" | Grant FLS first or do the work in deployed code |
| Tests depending on time of day | Flaky | Fix the clock via an injectable time source |
| Schedulable tests using the production job name | Collide with the real scheduled job | Pass a test-only job name |

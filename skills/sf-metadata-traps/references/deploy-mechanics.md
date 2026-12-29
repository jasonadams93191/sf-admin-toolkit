# Deploy mechanics

| Trap | What happens | Rule |
|---|---|---|
| `--source-dir` pointed at an object meta file | Pulls in every decomposed child in the project | Use an explicit manifest; log component counts by type and stop on a type the plan does not name |
| A new flow, test class or permission set missing from the member list | Validate passes; the deploy misses the component | Before each validate, list new files (`git status --porcelain`) and confirm each is in the manifest |
| Hand-written manifest at an older API version | Properties rejected ("not valid in version") | Manifest `<version>` = `sourceApiVersion` |
| A validation that ran 0 tests | Green but proves nothing; cannot be quick-deployed; a `Class.method` list can match nothing | Check `numberTestsTotal` > 0 |
| Quick deploy after another deploy landed | Refused (`INVALID_ID_FIELD` or "Job ID can't be used") | Hold at most one validation for quick deploy; otherwise run a full deploy with the same tests |
| Coverage from a validate of a test-only package | No coverage rows | Measure with `sf apex run test --code-coverage` after deploy |
| Repo drift | The repo and the org disagree | Retrieve each component before trusting the repo; commit what the org returns after each deploy |
| Several open branches each carrying a "sync from org" commit | Later merges conflict on the same files | Merge in deploy order; resolve conflicts to the newest retrieve and prove by hash |
| A retrieve that fails or returns nothing | A script writes an empty or stale file and validates it | Assert no `files[].state` is Failed and each file is non-empty |
| RecordType retrieve naming only some picklist fields | Retrieved file holds only those blocks; committing it drops the rest from the repo | Name every picklist field the record type carries |
| `sf project convert mdapi` or a retrieve with output outside the project | Status 0 with an empty result | Check result counts, not status alone |
| `sf project convert source -d` | `-d` means output dir there; the validate after it runs on nothing | Spell out `--source-dir` / `--output-dir`; check convert JSON status |
| `sf org list metadata` `lastModifiedDate` | Epoch (1970) for custom metadata records and several other types | A delta sync retrieves those types in full |
| Anchored string edits of retrieved XML written for CRLF | Retrieves use LF; the edit silently fails | Detect the file's newline before editing |
| A generator that inserts into an existing file | Running it twice duplicates entries | Rebuild from a fresh retrieve or check before inserting |
| Picklist value sets merged from several sources | "Duplicate picklist value" when values differ only by case | Dedupe case-insensitively |
| Value with `&` in a record-type picklist | Must be `%26` | URL-encode |
| Value added to an unrestricted picklist | Not on any record type, so users cannot pick it | Add it to every record type's list in the same package |
| Adding steps to an approval process that was ever active | Validate fails | Ship as a new process; deactivate the old one unchanged |
| Approval email templates for Platform-licence approvers | Approval tests fail | Use a Classic HTML template for those users |
| `<selfRegistration>` in a CustomSite | Validate rejects it at that position | Omit it from the file |
| Custom object `enableSharing`, `enableBulkApi`, `enableStreamingApi` differ | Validate fails: all three must match | Set them together |
| New long text field on an object near its limit | Long text fields share a per-object character budget | Sum existing long text lengths before sizing a new one |
| Installing a managed package on a fresh org | Fails on a feature the package requires (for example Digital Experiences) | Check the package's prerequisites first |
| `sf apex run test --synchronous` with several classes | Errors or runs nothing | One class per synchronous run; for many classes use one async run with `--code-coverage` |
| Parallel full test runs | `UNABLE_TO_LOCK_ROW` when tests write settings on the running user | Use a dedicated test user per test; avoid parallel runs that share setup rows |
| A bypass permission set on the deploying user | Automation and validation rules skip; tests and coverage mislead | Remove bypasses before test runs; flow tests run as a non-bypass user |
| A test that needs more than one record through heavy automation | `LIMIT_EXCEEDED` from flows in tests | Bypass flows for the test user via a hierarchy setting where the logic under test is not the flow |
| Tests in classes whose trigger chain is near 100 SOQL | Unrelated tests fail "Too many SOQL queries: 101" | Run a baseline first; move work to Queueables; in tests run the first DML chain before `Test.startTest()` |
| A test inserting an inactive record type | `INVALID_CROSS_REFERENCE_KEY` | Check `RecordTypeInfo.isActive()` |
| Writing a formula field in a test or insert | Insert fails | Set formula values in tests via `JSON.deserialize`; write source fields only |

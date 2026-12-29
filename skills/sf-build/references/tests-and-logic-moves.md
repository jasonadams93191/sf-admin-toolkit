# Tests and logic moved between tools

- Test factories read the active validation rules on each object they write and satisfy them.
- A rule that keys on a picklist value sets that picklist explicitly in every fixture; read the field's default first.
- Tests of USER_MODE code run inside `System.runAs` as a user built like real users (licence, permission sets).
- Assert messages are literals or `String.valueOf(...)`; a null message throws.
- No Id literals in tests or comments; build fake Ids from `getKeyPrefix()` at runtime.
- When logic moves from a record-triggered flow to Apex, write an equivalence table first: running context (flows run in system context), every bypass, each formula function vs its Apex counterpart (`ADDMONTHS` keeps month ends, `Date.addMonths` does not; `DATEVALUE` of a datetime is the GMT day), order of execution. One test per row.
- A change that inserts into an object with a unique key lists every other writer of that key, one test each.
- Test every callout branch with a mock that records which endpoint was called.

See `sf-test-data-seed` for seeding data and `sf-metadata-traps` for compile traps that static analysis misses.

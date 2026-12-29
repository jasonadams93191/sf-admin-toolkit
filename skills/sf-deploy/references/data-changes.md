# Bulk data changes

Backfills, re-saves and data fixes over more than a handful of records:

1. Deploy the logic first so new records stay correct.
2. Dry run: the same script with DML disabled and the same WHERE clause, reporting records in scope, held back (with reason) and expected changes.
3. Write proof, held and undo files (Ids plus prior values of every field the script, or automation it fires, can change). Keep sensitive values out.
4. Production or copy sandbox: typed confirmation naming org, object, filter and dry-run count.
5. Run one proof record, then the rest. Use `--json`, check `result.success`.
6. Re-query and compare with the dry run. Roll-ups onto shared parents: group by parent with a savepoint per group.
7. Record counts and files in the manifest.

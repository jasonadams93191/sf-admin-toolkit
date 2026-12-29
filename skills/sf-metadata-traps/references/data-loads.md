# Data loads and scripts

| Trap | What happens | Rule |
|---|---|---|
| A backfill on a field automation listens to | Flows, triggers and roll-ups fire on live records | List every reader of the field; bypass deliberately with a dedicated loader setting, or plan the effects |
| A flow bypass during a load | Apex triggers still run and set defaults | List Apex trigger defaults on every loaded object; read back every loaded money field |
| CSV with a UTF-8 BOM | Bulk API "Failed to parse CSV"; nothing written | Write UTF-8 without BOM; check the first bytes are not `EF BB BF` |
| Line endings | `sf data import bulk` rejects a mismatched file | Match `--line-ending` to the file (LF or CRLF) |
| Delimiter guessing | Values with `;` (multi-select picklists) make the CLI choose semicolon | Pass `--column-delimiter COMMA` |
| Bulk CLI verbs | There is no `sf data insert bulk` | Insert: `sf data import bulk`; update: `sf data update bulk`; upsert: `sf data upsert bulk --external-id`; check `--help` in the dry run |
| Failed bulk job Id | Lives under a different JSON key than successful ones | Read all known shapes; log the job Id before checking status; fetch `/jobs/ingest/<id>/failedResults/` |
| Bulk JSON summary | `processedRecords` can be absent | Verify with a read-back count, never the CLI summary alone |
| `sf data query` over 10,000 rows | Silently capped | Raise `SF_ORG_MAX_QUERY_LIMIT` and assert `totalSize == len(records)`; use bulk export for large sets |
| Large `IN` lists | Hit SOQL or command-line length limits | Chunk to about 100 Ids; pass queries with `--file` |
| Hundreds of fields in an export | Command line too long | Put the SOQL in a file; `sf data export bulk --query-file` |
| Queries sized by object, not rows | Chunked queries run far too long | Count first; above a few thousand parents use bulk export |
| Field names typed from memory | Queries fail or match nothing | List fields first (`sf sobject describe`, `FieldDefinition`); copy names from the list |
| `FieldDefinition` queries | No `IsCustom` filter, no `OR` | Filter only on `EntityDefinition.QualifiedApiName` and filter locally |
| `EntityDefinition` without a selective filter | Does not support `queryMore` | Filter by key prefix or add `LIMIT` |
| An empty result from a failed query | Read as zero rows | Check status; treat failure as unknown; re-query by key before inserting |
| State and country picklists enabled | Free-text states fail `FIELD_INTEGRITY_EXCEPTION` | Load `StateCode` / `CountryCode` fields (two-letter values) |
| Task or Event `WhoId` filtered with person-account Account Ids | 0 rows | Map to `PersonContactId` for Who fields |
| Upserting the full set after a pilot | Pilot rows are reset to the file's values | Exclude pilot keys or leave state fields out of the upsert |
| Splitting a CSV by line | Newlines in long text corrupt records | Split by CSV record with a real parser |
| One target field fed by date and datetime sources | Date-only values fail datetime parsing | Normalise to the target type (noon UTC keeps the calendar day in most zones) |
| Plain text loaded into rich text | Text in angle brackets is stripped | Escape `<` and `>`; compare after HTML-decoding |
| Blanking a date field with a single-record update | Fails to deserialize | Use bulk update with `#N/A` |
| Moving a unique or external-Id value between records | `DUPLICATE_VALUE` | Free the value on the source in an earlier DML |
| A time window that includes a migration | Returns every migrated row | Filter on a non-migration marker; `COUNT()` before listing |
| Records whose source status went stale | Child statuses load as live | Map child status by the parent's state in the dry run |
| Activity attributed to "automation" | Often a shared human login | Check `LoginHistory`, `CronTrigger`, `AsyncApexJob` ownership before concluding |
| Several source objects feeding one target | Key lookups resolved against one source only | Resolve the source by legacy-Id key prefix |
| Scripts read as ANSI | Curly quotes break parity checks | Read and write UTF-8 |
| Shell scripting pitfalls (case-insensitive variables, aliases, unchecked exit codes) | Silent wrong results | Stop on error, check each exit code, confirm the end state before reporting |
| A loop that prints success without checking exit codes | Every item reports success | Check the exit code per item; verify the end state |
| Bulk deletes | Irreversible | Export or list every target first; confirm each |

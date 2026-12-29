# Reports and dashboards

| Trap | What happens | Rule |
|---|---|---|
| A report average compared with SOQL `AVG` | Reports count blanks as zero; `AVG` skips them | Mirror a report average as `SUM` / `COUNT` of the same rows; check the denominator |
| Duration averages (days to close) divided by every record | Open records count as zero days, so the process looks faster | Divide by records that have the end date; show that count beside the average |
| `runningUser` takes a username | A placeholder or Id fails to deploy | Replace with the target org's username |
| Static dashboards and "my" filters | Show the running user's data to everyone | Use dynamic dashboards (limited per org) or team views with owner filters |
| A report on a master-detail child via a `CustomEntityCustomEntity$...` path | Validate fails "Report is Obsolete" | Build a custom report type (parent + child relationship) |
| Report column, filter or grouping not in the report type | Validate fails `Invalid field name`; custom report types list fields explicitly | Diff every field reference in the report XML against the report type describe; add fields to the type in the same deploy |
| Outer-join ("with or without") report types | Child filters keep parents with no child | Use inner-join types for child counts; verify by running the report through the Analytics API |
| Filter on a value that is really a formula bucket | Returns 0 forever | Check every filter literal against the live picklist or formula |
| Porting filters between orgs | Filter values or user names do not exist in the target | Map each literal (picklist values, user names) to the target; drop filters matching 0 and say so |
| Mapping fields between orgs by label or similar counts | The target field is fed by another source | Prove the mapping by legacy-Id overlap counts |
| Full report run vs dashboard tile | Counts differ (the tile groups or filters further) | Compare tile to tile after a dashboard refresh |
| Analytics API grand total | `factMap['T!T'].aggregates[0]` is the first summary, not the row count | Use the index of `RowCount` in `reportMetadata.aggregates` |
| Dashboard read through REST before a refresh | Components return `NO_DATA` | Refresh, wait for completion, record the refresh time |
| More than 20 components or 3 filters per dashboard | Deploy refused | Count before building; split into several dashboards |
| Analytic snapshot mapped on the first grouping | Rejected; regrouping the source breaks it | Use scheduled Apex writing to a snapshot object |
| Donut components | Validate fails on missing `chartAxisRange`, on `showPicturesOnCharts`, or with `autoselectColumnsFromReport` | Keep `chartAxisRange`/`axisBinding`, drop `showPicturesOnCharts`; donut only when its grouping is the first report grouping |
| Table components | "column is missing" when a column is not in the report | Keep only columns present in the report |
| `sortColumn` on a ported report | Validate fails on an unmapped field | Map `sortColumn` with the columns, or drop it with `sortOrder` |
| Report and dashboard XML drafted from examples | Repeated validate failures | Folder meta file is `<Folder>-meta.xml`; grouping fields not repeated in columns; `legendPosition` only on multi-series, pie or donut; grouped and stacked charts need `secondaryGroupingColumn`; metric, gauge and table components need indicator colours; one `dashboardFilterColumns` per filter, in filter order; `PARENTGROUPVAL` needs `downGroupingContext` |
| Status or stage values renamed in a migration | Status filters return 0 or the wrong set | Cross-tab source to target values per record before porting filters |
| One stage name read as an outcome across systems | Different systems use the same stage for different outcomes | Cross-tab the stage against the actual outcome before mapping |
| A data gap blamed on missing data | A backfill gets planned for the wrong cause | Prove the cause with a `GROUP BY` before planning a backfill |

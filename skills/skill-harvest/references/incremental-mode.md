# Incremental mode

For repeat runs ("run it again", weekly, monthly):

1. Read the previous `register.md` and `00_log.md` in the output folder. If none exists, run a full harvest.
2. Read only what changed since the last run date: new or modified files, new chats, new connector items. Use dates and listings to find them.
3. Update counts on existing rows, add new rows, and mark rows whose problem has stopped appearing.
4. Re-check any draft or edit the user has since installed: did the pattern stop? Note it as working or still recurring.
5. Write a dated register (`register-<YYYY-MM-DD>.md`) and a short "what changed" list; never overwrite the previous one.

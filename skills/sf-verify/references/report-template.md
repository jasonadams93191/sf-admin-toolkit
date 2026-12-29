# Verification report template

```
Verification - <alias> (<type>) - <YYYY-MM-DD hh:mm TZ>
Manifest: <path>   Deploy: 0Af...   Commit: <sha>   Counts as of: hh:mm
PASS 24   FAIL 2   WARN 1   LIMIT 1   SKIP 1

CRITICAL
  x fls_set  My_Object__c.Sensitive_Field__c  no FLS on My_Perm_Set
FAILURES
  x flow_active_version  My_Flow  active v3, this deploy created v4
  x class_access  My_Perm_Set  2 of 3 controllers; missing MyController
WARNINGS
  ! fls_set  granted, not in manifest: My_Object__c.Old_Note__c
LIMITS
  ~ <assertion>  <what could not be shown and what would show it>
DRIFT / REPO DRIFT
  ! ApexClass MyHelper  in org, not in repo
SKIPPED                       To close it
  - behaviour (req 3)         needs a test user on the Support profile
NOT TESTED
  - <variants not run>
```

| Verdict | Meaning |
|---|---|
| PASS | Asserted against the live org and held |
| FAIL | Asserted and did not hold |
| WARN | Held, with a risk worth a decision |
| LIMIT | Platform or tooling could not show it; say what would |
| SKIP | Not run; give the reason and what closes it. Not a pass |
| owed | Waiting on the first real event. Not a pass |
| pre-existing | Qualifier on a FAIL or WARN that predates the change, with evidence |

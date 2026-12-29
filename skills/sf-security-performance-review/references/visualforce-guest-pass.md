# Visualforce, Sites and guest pass (G)

### G — Visualforce, Sites and guest users

Runs whenever the change touches a Visualforce page, a public Site, an Experience Cloud page, or any controller a guest can reach.

- **Reach.** List every method a guest can call (`controller`, `extensions`, `@RemoteAction`, `@AuraEnabled` in a guest-accessible component). All are in scope, not just the edited one.
- **Guest profile.** Guest users should have minimal object access; guest record access comes from guest sharing rules, not from `without sharing`.
- **`without sharing` on a guest path** needs a header justification; then the query must be bound to a token or link and filtered on expiry, with `LIMIT 1` where one record is expected. Unjustified is major.
- **Tokens.** Generated with `Crypto.generateAesKey` / `Crypto.getRandomLong` encoded with `EncodingUtil`, never a record Id or timestamp; expiring; single-use where possible. State what data the token returns. Unchecked token strength is a gap, not a pass.
- **Output encoding.** `{!HTMLENCODE()}`, `JSENCODE`, `URLENCODE` in Visualforce; no `escape="false"` on user data.
- **CSRF and redirects.** No state-changing GET; no open redirects from a `retURL` parameter.

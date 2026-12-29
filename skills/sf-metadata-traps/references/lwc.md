# LWC traps

| Trap | What happens | Rule |
|---|---|---|
| Source-format LWC files placed directly under `lwc/` with no bundle folder | Deploy succeeds and skips them; a page that uses the component then fails | Keep each bundle in `lwc/<name>/`; count components by type before validating |
| `event.target` after an `await` | Null because of shadow retargeting | Capture the element before the first `await` |
| `value={x}` on a textarea | Not bound reliably | Set `element.value` in code |
| Date/times formatted in the browser time zone | Wrong times for users in another zone | Use `@salesforce/i18n/timeZone` with `Intl.DateTimeFormat` or `lightning-formatted-date-time` |
| `refreshApex()` on a `lightning/ui*Api` wire | Does nothing; it only refreshes Apex wires | Use `notifyRecordUpdateAvailable` for UI API data, or feed lists that must refresh from a cacheable Apex method |
| `getPicklistValues` labels and values | Come back HTML-escaped (`&amp;`) | Decode before display or write; verify existence with the describe |
| `Decimal.format()` | Drops trailing `.00` | Assert the formatted value, not a hand-built string |
| A headless quick action (`@api invoke()`) launched by a component that opens actions by URL | Modal spins; `invoke()` never runs | Test the action through the path that launches it; use a URL-addressable component for full-page flows |
| Browser tab opened before an LWC deploy | Keeps the old bundle | Hard refresh before every live check; tell users to refresh after UI deploys |
| External fonts or CSS | Blocked by CSP | Ship as a static resource and use `loadStyle`; add trusted sites only when necessary |
| Duplicate `id` attributes in a template | Rendered ids are rewritten; lookups by id fail | Use `data-*` attributes and `querySelector` |
| Several Apex calls per component load | Slow page paint | One composed call returning a DTO; `cacheable=true` for reads |
| Test factories for objects with validation rules | Tests fail on rules the factory never satisfied | Read active `ValidationRule` rows (Tooling) for each object before writing the factory |

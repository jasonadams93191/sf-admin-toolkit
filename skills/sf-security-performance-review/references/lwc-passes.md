# LWC passes (E and F)

### E — LWC page-load architecture

Apex round-trips and render churn dominate Lightning page paint time. Check, and list each as run or skipped with a reason:

- **Single-call hydration.** One wire or imperative call returning a composed DTO beats one call per section.
- **`@wire` with `cacheable=true`** for reads so Lightning Data Service caching serves repeat views.
- **Light lifecycle hooks.** No Apex calls in `renderedCallback`; keep it idempotent; keep `connectedCallback` cheap.
- **Lazy render.** Tabs and accordions render content only when active (`lwc:if`).
- **No reactive churn.** Do not rebuild large arrays in getters; decorate data once in the setter or wire handler.
- **Base components** (`lightning-record-picker`, `lightning-record-edit-form`, `lightning-datatable`) over hand-rolled ones; they enforce FLS and render efficiently.
- **Debounce** type-ahead input before calling Apex.
- No `console` statements in shipped code; no `localStorage` for state that should be reactive.
- `refreshApex` only refreshes Apex wires; UI API wires need `notifyRecordUpdateAvailable` or a refreshable Apex source.

### F — LWC security

- Client-supplied filter values are bound variables in Apex, never concatenated into SOQL. Validate sort fields and object names against an allow list.
- No secrets in JavaScript. No `lwc:dom="manual"` + `innerHTML` with unsanitised input.
- Data returned to the component matches the user's FLS unless a documented exception applies.
- External scripts and styles load from static resources; third-party hosts must be in CSP Trusted Sites. Check Lightning Web Security behaviour with `guide_lws_security`.

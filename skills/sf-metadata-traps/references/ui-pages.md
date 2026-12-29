# Lightning pages, layouts, actions and list views

| Trap | What happens | Rule |
|---|---|---|
| App Builder saves and record-level config edits | Leave no `DeployRequest`; a deploy from an older file overwrites them | Read `LastModifiedDate` on every FlexiPage before deploying; retrieve fresh and overlay only additions; re-check right before a quick deploy |
| FlexiPage redeployed exactly as retrieved | Can fail on properties App Builder saves but the Metadata API rejects (for example a tabset `label`) | Validate the untouched retrieve first to separate old faults from your change; strip only the rejected property |
| `force:relatedListSingleContainer` for a custom child relationship | Validate fails "Could not find related list" | `relatedListApiName` is the relationship name with `__r`; standard relationships have no suffix |
| "We couldn't retrieve the design time component information for component c:<name>" | The LWC the page places is neither in the org nor in the package | Check `LightningComponentBundle` (Tooling) and the package tree; a page and its new LWC validate together when the bundle sits in `lwc/<name>/` |
| Visibility rule on a picklist with an empty `rightValue` | Validate fails | One `EQUAL` filter per value with a boolean filter, or copy the form an existing page uses |
| Base page retrieved at an older API version | Newer properties are missing from the built page | Re-retrieve the live page; apply only additions |
| Description over 255 characters | Deploy fails | Check lengths before validate |
| Page activated for one profile only | Everyone else sees the default page | Check activation by app, record type, profile and form factor |
| App + record type page activation | Stored as `CustomApplication` `profileActionOverrides`, one row per record type × profile × form factor | Retrieve the app fresh and add rows; keep the org default as fallback |
| `&` in generated labels | File does not parse | Escape as `&amp;`; parse every generated XML file before validating |
| Rich-text component HTML retrieved back | Org re-escapes quotes, so a byte compare fails | Compare after normalising escaping |
| A layout with no `platformActionList` | Users see inherited default actions; adding one action replaces them all | Read current actions first (UI API `/ui-api/actions/record/<Id>`) and write all of them plus the new one |
| Retrieved layout fails validate "excludeButtons, no such standard action" | The retrieve returns entries the deploy API rejects | Confirm the action is absent in the org, remove only that line, diff against the retrieve |
| Read-back retrieve with `--output-dir` outside the project | Fails or writes nothing | Retrieve inside the project; assert files were written |
| "I can't see the new field" from a user with FLS | Metadata deploys carry no layout placement | Check assignment, then `ProfileLayout` (Tooling) for the user's profile, then the record page's field instances |
| Field "added to the layout" on a Dynamic Forms page | Users never see it | Count `fieldInstance` in the active page; if above 0, add the field to a field section in the page |
| Record page whose detail panel renders a layout with only system fields | Reported done; users see none of the fields | Build layouts from the describe; open one record per page and compare before reporting done |
| A dependent picklist greyed out for everyone | The controlling field is not on the page | Confirm the controlling field is on the layout or page |
| A component property read as a managed package's setup state | Property is blank while the package is configured elsewhere | Check the package's own setup page; never infer it from a page property |
| Lightning page cache | A deployed page stays invisible after reload | Verify in App Builder or a fresh session |
| Shadow DOM | Browser automation `find` misses record-page tabs | Verify by describe or query, not by eye |
| Navigation to a quick action using `standard__quickAction` for some component types | Nothing opens | Navigate to `/lightning/action/quick/...` or use a URL-addressable component |
| Changing an existing quick action's `Type` (Flow to LWC) | Validate refuses | Create a new action and repoint the button |
| Inline edit from list views on objects with several record types | Blocked regardless of UI settings | Do not promise it; use an editable related grid or a custom list component |
| List view column `CREATED_BY` on a custom object | Validate fails "Could not resolve list view column" | Copy column tokens from an existing list view on the same object |
| List view `RECORDTYPE` filter naming a managed record type | Validate fails | Include the namespace (`ns__Obj__c.ns__TypeName`); read `RecordType.NamespacePrefix` first |
| Column configuration stored as data by a managed grid or list component | A metadata change does nothing | Find the configuration records; change them as a data update, counting per-user personalizations first |

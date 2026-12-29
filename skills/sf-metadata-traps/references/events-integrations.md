# Platform events, inbound webhooks and integrations

| Trap | What happens | Rule |
|---|---|---|
| Changing `PlatformEventSubscriberConfig` user | Deploy succeeds but the running trigger keeps its cached user | Suspend, then Resume (not "Resume from Tip", which skips queued events); verify `EventBusSubscriber.Status = Running` and the next event's processing user |
| Subscriber config in Apex tests | Ignored; tests run as Automated Process | Prove the running user with a `runAs` test |
| Inbound records written through a Site | `CreatedById` is always the guest user | Check the processing user on `LastModifiedById` |
| A related record the integration creates, built on only one entry path | Other entry paths produce no record | Test matrix with one row per entry path; assert the related record on each |
| A staleness check comparing an event time with a stamp your own outbound call writes | The partner's update looks stale and is skipped | For each compared stamp, list who writes it and when; test your write landing after the partner's event; lock the parent row (`FOR UPDATE`) where repeats can race |
| Automation on a record fed by both inbound and outbound paths | Inbound records trigger outbound logic | Add a direction check to every flow and trigger on the object |
| Outbound callout that commits the partner Id only after later callouts | The partner's first webhook finds no record and is dropped | Commit the partner Id right after the first callout, or re-queue unmatched updates once before dropping |
| Parsing webhook payloads by regex | Matches nothing when keys differ from expectations | Parse JSON; list keys from one real event before writing code |
| Records a connector writes under one user's OAuth token | Every record shows that user as creator | Find the connector user via `OauthToken` by app; set owner explicitly on copies; show Owner, not Created By |
| Integration DML with `allOrNone=false` hitting a validation rule | Row is dropped silently | Read active validation rules on every target object; default required companion fields in the mapper; log partial failures |
| Assumed data direction (which system originates a record) | Integration built backwards | Confirm direction per record type before design |

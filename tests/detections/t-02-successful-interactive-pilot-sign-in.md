# T-02 | Successful interactive pilot sign-in

Outcome: standalone security signal. See the [validation record](../../evidence/T-02-successful-interactive-pilot-sign-in/README.md) for execution status.

## Query contract

- Render a local copy of the [versioned query](../../detections/identity/t-02-successful-interactive-pilot-sign-in.kql). Replace `__ENTRA_WORKSPACE_ID__` with the Other Log Analytics workspace customer ID, `__PILOT_OBJECT_ID__` with the authorized pilot object ID, and `__DIRECTORY_TENANT_ID__` with the tenant ID. Use ISO 8601 UTC values for `__START_UTC__` and `__END_UTC__`. Run from Security Logs.
- Use a bounded UTC test interval that contains both controls. Match the authorized pilot by Entra object ID and directory tenant, require an interactive sign-in, and use the documented result code for success.
- Return event time, sign-in event ID, Entra tenant ID, user object ID, UPN and source IP. Review which fields are populated before using them as downstream keys.
- Candidate entity mapping for later use is Account with `AadUserId` and `AadTenantId`, plus IP with `Address`. Record observed field quality and any missing columns. Perform runtime entity validation if a later rule uses these columns.

See [SigninLogs](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/signinlogs) and [Sentinel entity identifiers](https://learn.microsoft.com/en-us/azure/sentinel/entities-reference).

## Acceptance criteria

| Case | Expected observation |
| --- | --- |
| Positive control | A known successful interactive sign-in by the approved pilot appears in the source and matches the signal by event ID. |
| Failed sign-in | A known failed interactive sign-in by the same pilot appears in an independent source check in the same interval. Its event ID is absent from the success set. |
| Conflicting or absent event ID | A success row sharing an ID with a failure in the same scoped window is excluded. A success row with no ID is excluded. |
| Scope checks | Events outside the selected tenant, pilot or window and non-interactive rows are excluded. Use a reviewed, harmless fixture if the live sample lacks a suitable control. |
| Output | Event time, event ID, account identifiers and source IP can be inspected. Record missing fields and assess downstream impact before use. |

Record query revision, source alias, observed UTC bounds, execution identity role, counts, control results, and any partial errors. Use a local identifier mapping in published evidence. A failed operation that never appears in telemetry leaves the negative control inconclusive. Record successful use as baseline activity and capture repeated rows, session behavior or late arrivals before proposing tuning.

For the [synthetic test](t-02-signin-fixture.kql), substitute the source expression with the fixture's parenthesized `datatable` and use the exact test inputs listed in its comments. The filter and projection are identical to the interactive query. Check the returned event ID set against the two expected IDs. Check live results independently by querying the same pilot and interval with both result codes in scope, then compare event ID sets.

Capture query validation, synthetic validation and live telemetry validation independently. Scheduled execution, alert generation and incident generation are outside the T-02 signal test. Publish reviewed artifacts under [T-02](../../evidence/T-02-successful-interactive-pilot-sign-in/README.md).

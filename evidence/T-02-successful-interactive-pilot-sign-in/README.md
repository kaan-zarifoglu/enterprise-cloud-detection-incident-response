# T-02 | Successful interactive pilot sign-in evidence

Status: Validated as a standalone security signal on 2026-12-28. See the [test contract](../../tests/detections/t-02-successful-interactive-pilot-sign-in.md) and [versioned query](../../detections/identity/t-02-successful-interactive-pilot-sign-in.kql).

| Validation layer | Status | Evidence |
| --- | --- | --- |
| Query validation | Pass | Azure Monitor Logs API returned the six expected columns from Security using the Other `SigninLogs` source. The operator ran both the control query and the rendered signal query without partial errors. |
| Synthetic test validation | Pass | The 12-row fixture returned only `positive-at-start` and `positive-in-window`. It excluded failed, wrong-user, wrong-tenant, non-interactive, missing-result, mixed-outcome, missing-ID and out-of-window rows. |
| Live telemetry validation | Pass | The signal returned all 44 eligible success rows across 39 distinct IDs. All 32 failed IDs were absent from the result. |
| Entity field review | Pass | Event time, sign-in ID, directory tenant, user object ID, UPN and IP were populated in all 44 returned rows. This checks field presence for candidate mappings. |
| Analytics rule execution | Outside T-02 scope | T-02 is a standalone signal. |
| Alert creation | Outside T-02 scope | T-02 is a standalone signal. |
| Incident creation | Outside T-02 scope | T-02 is a standalone signal. |

## Live controls

- Source and context: Other Entra workspace, queried from Security Logs as the lab operator. The pilot and tenant matched the Phase 01 local configuration.
- Event-time window: `[2026-12-21T10:04:01Z, 2026-12-28T10:04:01Z)`. Existing lab telemetry supplied both controls.
- Independent source check: 77 interactive pilot rows, with 45 success rows across 40 IDs and 32 failure rows across 32 IDs. One ID appeared with both outcomes.
- Signal check: the mixed-outcome ID was excluded, leaving 44 eligible rows across 39 IDs. Counts and distinct ID sets matched the independent comparison. The signal retained five rows beyond the distinct ID count.
- Query file SHA-256: `6255CC296B946A52EDAA9D45B5CAAD7BB097C7A23703CB5586A3C3749D314746`.

The initial success-only filter admitted a shared ID through its success row. The validated query uses a [left anti join](https://learn.microsoft.com/en-us/kusto/query/join-leftanti) to exclude IDs with an observed failure in the same scoped window. This may discard a legitimate success when an ID spans multiple outcomes. Review that trade-off before using the signal for T-05. A later arrival can change an ID's classification on rerun. Repeated success rows also require explicit handling before counting sign-ins or correlating sequences.

The evidence records aggregates and synthetic fixture labels. See the [evidence policy](../../SECURITY.md).

# Phase 04 | Threat hunting

**Status:** Historical hunt scope complete. H-01 through H-08 have been reviewed. H-02, H-05 and H-06 document insufficient history for representative anomaly baselines. H-07 verified a historical Sentinel Audit gap and subsequent delivery. H-08 verified the historical managed-identity lifecycle and found zero complete interactive pilot sequences. See the [strategy](threat-hunting-strategy.md), [query catalog](../hunting/README.md) and [summary and detection improvement backlog](../reports/threat-hunting/README.md).

## Phase 03 handoff

The Phase 03 portfolio milestone is documented. Live acceptance checks remain open. T-02 and T-04 passed as standalone signals. T-03 matched verified historical grants and a live pilot grant. The lab-scoped failed write is covered by fixtures and its live control remains open. T-05 passed three positive and 20 negative synthetic scenarios. Live historical telemetry produced one grant-to-read pair attributed to the managed-identity probe and zero complete pilot sequences. The Phase 03 follow-up on 2026-12-30 recorded three successful scheduled no-match runs, zero alerts and zero linked incidents. Health timing remains unresolved. The positive scheduled run, alert, incident and approved private client path remain open. [Phase 03 status](phase-03.md) · [T-05 evidence](../evidence/T-05-identity-to-secret/README.md) · [Runtime evidence](../tests/detections/t-05-sentinel-runtime.md)

## 04A | Readiness assessment

| Status | Area | Finding |
| --- | --- | --- |
| DONE | Core sources | Security has vault, scoped Administrative Activity and Sentinel Health/Audit. Management has the broader existing Azure Activity feed. Other is the canonical workspace for interactive Entra sign-in and audit searches. Preserve existing routes. [ADR 0003](decisions/0003-log-routing.md) |
| DONE | Retention and historical availability | Current table readbacks and retained aggregate results are below. All three workspace defaults are 30 days. The two sampled Activity tables retain 90 days. Observed history is substantially shorter for Activity and vault telemetry. |
| DONE | Cross-workspace queries | A Security-context operator query returned all five expected aggregates without a partial response. Prior pilot tests verified approved table reads and denial by scope for out-of-scope tables. [Scoped pilot access](../evidence/T-01-source-health/README.md#approved-deployment-and-pilot-retest) |
| DONE | Basic interactive sign-in quality | Across 345 rows sampled in Other, `IsInteractive` was true in all rows. `Id`, `UserId`, `AADTenantId`, `IPAddress` and `ResultType` had no empty values. Approximately 324 distinct native event IDs were observed. Inspect duplicate rows and outcomes before counting sign-ins. |
| NEEDS REVIEW | Correlation and entity quality | Use `AADTenantId` and `UserId` for account identity, `EventDataId` for Activity deduplication, and exact assignment ID, scope and recipient for grant/removal pivots. Management had 46 Activity rows without `_ResourceId`. Audit initiator population varies. Correlation IDs had zero overlap in the T-22 window. For vault outcomes, verify HTTP status and authorization alongside `ResultType`. [T-22 field and overlap checks](../evidence/T-22-kql-validation/README.md) · [H-01](../reports/threat-hunting/h-01-historical-key-vault-access.md) |
| NEEDS REVIEW | Per-principal history | H-02 verified only one active day for the pilot in the 21-day baseline. Other has workload sign-in telemetry under operator access. H-05 verified 22 service principal events across three active UTC dates and documented the insufficient per-principal baseline. Access for workload tables has not been demonstrated under the scoped SOC Reader role. [H-05 results](../reports/threat-hunting/h-05-unusual-service-principal-activity.md) |
| DONE | Rule inventory | Security has one enabled Fusion rule and one disabled Scheduled rule, T-05. Other has one enabled Fusion rule and zero Scheduled rules. Management returned `BadRequest` for the rules list and `NotFound` for the onboarding-state list. Phase 03 records Management outside Sentinel onboarding. |
| MISSING | Active scheduled coverage for lab scenarios | T-02 through T-04 are standalone KQL signals. Security's T-05 scheduled rule is disabled. Observe hunt results before proposing scheduled coverage for sign-in deviations, privilege and group changes, workload use, secret baselines or diagnostic changes. |
| DONE | Existing hunt results and repository KQL | H-01 was executed on 2026-12-29 and is documented with sanitized observations and versioned lifecycle KQL. T-22's earlier cross-source correlation checks are supporting evidence. [H-01 report](../reports/threat-hunting/h-01-historical-key-vault-access.md) |
| MISSING | Native hunting artifacts in Security | ARM returned zero saved searches in the `Hunting Queries` category, zero bookmarks and zero Hunts through the provider's preview endpoint. The separate hunt-session endpoint did not return an inventory. The catalog is maintained in Git. Native write permissions remain unverified. |

### Read-only Azure snapshot

Operator readback on **2026-12-30**, with a fixed **12:56 UTC** event-time cutoff. The query used `TimeGenerated` with an inclusive start equal to the table's Analytics retention lookback and an exclusive cutoff. The seven-day column covers the final seven days at the same bounds. Dates are UTC, and columns count log rows before deduplication. Retention describes query eligibility. The observed date span can contain gaps.

| Workspace and table | Plan | Analytics / total days | Rows in retention window | Last 7 days | First–last observed date |
| --- | --- | ---: | ---: | ---: | --- |
| Other · `SigninLogs` | Analytics | 30 / 30 | 345 | 109 | Dec 01–30 |
| Other · `AuditLogs` | Analytics | 30 / 30 | 1,265 | 283 | Dec 01–29 |
| Other · `AADServicePrincipalSignInLogs` | Analytics | 30 / 30 | 22 | 20 | Dec 14–24 |
| Other · `AADManagedIdentitySignInLogs` | Analytics | 30 / 30 | 2,160 | 2,046 | Dec 01–30 |
| Other · `AADNonInteractiveUserSignInLogs` | Analytics | 30 / 30 | 9,433 | 2,629 | Dec 01–30 |
| Management · `AzureActivity` | Analytics | 90 / 90 | 1,197 | 638 | Dec 19–29 |
| Security · `AzureActivity` | Analytics | 90 / 90 | 26 | 26 | Dec 28–29 |
| Security · `AZKVAuditLogs` | Analytics | 30 / 30 | 103 | 103 | Dec 27–30 |
| Security · `SentinelHealth` | Analytics | 30 / 30 | 49 | 49 | Dec 29–30 |
| Security · `SentinelAudit` | Analytics | 30 / 30 | 4 | 4 | Dec 29 |

The Security-context query for **2026-12-23 12:56 UTC through 2026-12-30 12:56 UTC** reproduced the seven-day totals for both Activity copies, vault audit, sign-ins and Entra audit. Both Activity copies had populated `EventDataId`; operation filters returned 54 role assignment write/delete rows and 16 diagnostic-setting write/delete rows in Management, and four and six respectively in Security. These are operation records across statuses. Security vault telemetry contained two `SecretGet` rows. The service principal table returned data on three UTC dates. These are aggregate source checks and support the later hunt-specific scope and access checks. [Retention guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/data-retention-configure) · [Cross-workspace query guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/cross-workspace-query)

## H-02 execution

**Unusual Sign-in Patterns.** The authorized read-only run found 17 baseline events on one active day and 53 review events on four active days. Six review IPs were absent from the sampled baseline. The hunt is classified as **Insufficient Telemetry**. See the [verified run and findings](../reports/threat-hunting/h-02-unusual-sign-in-patterns.md) and [versioned KQL](../hunting/identity/h-02-unusual-sign-in-patterns.kql).

### KQL concepts used in H-02

**let** names the UTC bounds and reusable datasets. **summarize** groups event rows, **bin()** rounds the initiation time down to the requested bucket, and **countif()** counts each outcome. **arg_max()** selects the latest observation per native sign-in ID. A **leftanti** join identifies IP addresses present in review and absent from the baseline. Read the report for the limitations of that comparison.

[SigninLogs schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/signinlogs) · [KQL aggregation tutorial](https://learn.microsoft.com/en-us/kusto/query/tutorials/use-aggregation-functions) · [Microsoft Entra duplicate sign-in records guidance](https://learn.microsoft.com/en-us/entra/identity/monitoring-health/howto-analyze-activity-logs-log-analytics)

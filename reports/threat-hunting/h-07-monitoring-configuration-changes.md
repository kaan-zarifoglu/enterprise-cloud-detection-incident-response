# H-07 | Monitoring Configuration Changes

**Hunt type:** Historical monitoring configuration and telemetry coverage review
**Business risk:** Misconfigured or removed diagnostic settings can hide privileged changes and incidents from defenders.
**Hypothesis:** Historical diagnostic-setting changes may explain missing expected events, reduced coverage or a delayed start to collection.
**Objective:** Identify writes and deletes, verify intended destinations and categories, and compare expected source events with destination ingestion.
**ATT&CK reference:** [T1685.002 · Disable or Modify Cloud Log](https://attack.mitre.org/techniques/T1685/002/) is the candidate risk behavior. The verified Sentinel scope error was a deployment configuration issue.
**Sources and permissions:** Security and Management `AzureActivity`; Security `AZKVAuditLogs`, `SentinelHealth`, `SentinelAudit` and `StorageBlobLogs`; Azure Activity Log and current ARM diagnostic-setting read access.
**Expected behavior:** Logged writes/deletes match approved deployment changes, and eligible source events reach the intended workspace after route startup.
**Suspicious indicators:** Unexplained route deletion, a narrower category set or changed destination, or verified source events absent from the intended workspace after expected ingestion time.

## Execution and tests

The Azure Monitor Logs API returned a complete Security-context query on **2026-12-30 at 14:13:05 UTC** for the window **2026-12-01 00:00 UTC** inclusive through **2026-12-30 14:10 UTC** exclusive. The [versioned KQL](../../hunting/azure/h-07-monitoring-configuration-changes.kql) used locally supplied project scope and workspace identifiers. All workspace comparisons, ARM checks and native Activity Log requests were read-only.

1. Filter exact diagnostic-setting write and delete operations. Match the write request to its completion using correlation ID, exact setting resource ID, actor and tenant. Extract destination and enabled categories from the request where available. Deduplicate identical event IDs across the two Log Analytics feeds.
2. Compare native Azure Activity Log completions separately. Use the same setting scope, operation, status, correlation and event time when the native API and the exported table carry different event IDs. Confirm the current routes with ARM readback.
3. Compare Security subscription `Administrative` delivery by exported event ID across Security and Management. Separate before-deployment, startup, mature and recent-tail intervals. Validate Sentinel Audit delivery against successful source rule changes and distinguish connector health from scheduled rule health. Check the known early vault probe and the exact Corp Blob route separately.

**Synthetic control passed.** The [fixture](../../tests/hunting/h-07-monitoring-routes.fixture.kql) produced five terminal diagnostic changes and 13 distinct comparable Administrative events from 17 input Activity rows. The assertions covered cross-feed duplicates, failed writes, request actor mismatch, disabled category exclusion, startup and recent-tail separation, and missing versus delivered Sentinel Audit records before and after the scope correction.

## Diagnostic settings

Management returned **16** source diagnostic rows and Security **6**. Dedupe left **16 unique exported events**: seven write starts, seven successful writes, one delete start and one successful delete. A single actor object ID, **P-1**, was present on all eight exported successful changes.

| UTC completion | Operation and scope | Historical settings and evidence |
| --- | --- | --- |
| Dec 19 11:48:47–49 | Write · Management and Security subscription routes | Eight Activity categories to Management. The native source also logged the approved Corp and Connectivity route writes during the same rollout. [Project 01 central monitoring evidence](https://github.com/kaan-zarifoglu/enterprise-azure-secure-landing-zone/blob/main/evidence/T-05-centralised-monitoring/README.md) |
| Dec 20 21:37:35 | Write · Corp Blob service | `StorageRead`, `StorageWrite` and `StorageDelete` to Security. [Project 01 Blob security logging evidence](https://github.com/kaan-zarifoglu/enterprise-azure-secure-landing-zone/blob/main/evidence/T-12-blob-security-logging/README.md) |
| Dec 27 18:35:31 | Write · Lab Key Vault | Dedicated `AuditEvent` to Security. [T-21 deployment evidence](../../evidence/T-21-key-vault-audit-logging/README.md) |
| Dec 28 20:38:36 | Write · Security subscription | Additional Administrative-only feed to Security. The Management feed remained in service. [Phase 03 delivery evidence](../../terraform/stacks/03-detection-engineering/README.md#post-deployment-delivery-check) |
| Dec 29 10:17:56 | Write · Sentinel EyesOn | `allLogs` to Security at the monitoring enablement resource. |
| Dec 29 15:01:16–31 | Write, then delete · SentinelHealth and EyesOn | The corrected SentinelHealth setting was created first with `allLogs` to Security, then the old EyesOn diagnostic setting was deleted. [Approved forwarding correction](../../tests/detections/t-05-sentinel-runtime.md#forwarding-correction-and-post-apply-verification) |

**Native Activity Log comparison.** Five accessible subscription queries returned **14** terminal diagnostic operations, including **10 successes and four `Conflict` failures**. Eight successes matched the exported rows by correlation ID, operation, status, scope and event time. The two remaining successful writes and all four failures came from the December 19 setup sequence. The two absent successes were Corp and Connectivity subscription-route writes. Their current effective routing and later delivery are evidenced separately. The native API and exported ID representations differed for the matched rows, which is why the readback used the independent tuple.

**Current ARM readback.** Management, Security, Corp and Connectivity each retained an eight-category subscription route to Management. Security additionally retained the Administrative-only feed to Security. Sandbox returned no subscription route, consistent with the Project 01 design. At the lab vault, ARM returned dedicated `AuditEvent` to Security. At SentinelHealth, ARM returned `allLogs` to Security and the EyesOn diagnostic-setting list was empty. The corrected configuration matches the documented operating scopes. [Diagnostic settings guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/diagnostic-settings)

## Telemetry delivery and gaps

| Stream | Observed coverage and interpretation |
| --- | --- |
| Security subscription Administrative Activity | Before secondary routing, 141 comparable event IDs appeared only in Management. During startup there were four Management-only IDs and two present in both workspaces. The four were the diagnostic write start/completion and a What-If start/accept pair. After verified delivery at Dec 28 21:02:46 UTC, **all 24 comparable exported event IDs were present in both workspaces**. No eligible events were observed in the final two-hour tail. The native mature-window check found 24 eligible events. Twenty matched the strict source tuple in both workspaces. A targeted follow-up matched the remaining four RBAC events by exact assignment scope, correlation, operation and normalized status. Three UTC timestamps agreed exactly and one differed by 15.625 milliseconds. All 24 native events in the sampled mature interval were accounted for in both feeds. |
| Sentinel Audit | With the original EyesOn scope, two successful rule changes had no matching Sentinel Audit record. Before that setting, one earlier rule change also lacked a destination record. After correction, **all four** observed successful rule writes/deletes matched Sentinel Audit on operation and correlation ID. The first corrected-scope audit event was at Dec 29 15:10:52 UTC. |
| Sentinel Health | The original-scope interval had zero Health records. After correction, the query returned **51** Health rows, comprising 44 connector fetch-status events and seven scheduled analytics run events. First records appeared at 15:22:14 and 16:36:01 UTC respectively on Dec 29. Connector event delivery and scheduler-run timing remain distinct. The prior documented delayed scheduler evidence leaves service dispatch/publication timing unresolved. [Runtime and timing evidence](../../tests/detections/t-05-sentinel-runtime.md#late-t-05-scheduled-run-evidence) |
| Lab Key Vault audit | **103** rows were available on four UTC dates. The first recorded event was Dec 27 22:18:20 UTC. The early 18:36:13 UTC VaultGet probe still had zero matching events within a 15-second event-time tolerance in the dedicated table. The original probe is a specific evidence gap of unknown cause. Later audit delivery is verified. [T-21 proof and earlier probe limitation](../../evidence/T-21-key-vault-audit-logging/README.md) |
| Corp Blob service | ARM readback verified all three historical categories at the exact Blob scope. In the covered scope, Security held **143 StorageRead and one StorageWrite** row after the change. The first read was Dec 20 21:40:43 UTC. `StorageDelete` was enabled, with zero observed delete rows and no independent expected delete in this review. |

## Findings and follow-up

**Benign Administrative Activity** for the observed configuration sequence, with high confidence that the Sentinel correction matches the approved change. **Confirmed telemetry gap in the original Sentinel Audit configuration:** two known native rule changes were absent while the setting targeted EyesOn. Corrected-scope delivery is verified for the four sampled rule changes. The Key Vault probe and the original subscription deployment's native-only records are individual coverage limits. Quiet intervals alone supply no evidence that a route stopped delivering.

The hunt covers exact diagnostic-setting operations and the selected project streams. Tenant-level Entra diagnostic configuration, records outside retention, and other resource or management-group diagnostic providers require their own source checks. Native-vs-export matches apply to the observed sample. Timing and coverage conclusions should retain the source operation, expected category, UTC event time, and exact destination.

**Recommended actions:** Preserve expected-source event identifiers in future approved change validation. Compare diagnostic requests and current ARM state, then verify destination events after allowing for startup and ingestion. Keep the Sentinel scheduler timing investigation and the early Key Vault probe gap distinct from the current route checks.

**Detection improvement opportunity:** Add monitored-scope checks for diagnostic-setting deletion, category or destination drift, and missing destination delivery for a known eligible source event. Track approved replacements and ingestion grace periods as part of triage. See the [detection improvement backlog](README.md#detection-improvement-backlog).

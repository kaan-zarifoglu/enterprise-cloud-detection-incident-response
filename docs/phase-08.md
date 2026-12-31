# Phase 08 | Monitoring and ingestion report

**Status:** Measured and documented. The read-only operator query completed on **2026-12-30 at 18:35:20 UTC**.

The report covers the seven complete UTC days from **2026-12-23 00:00 UTC** inclusive through **2026-12-30 00:00 UTC** exclusive. It measures the selected operational tables in Security, Management and the canonical Entra workspace, labeled Other. Use the [versioned KQL](../reports/monitoring-measurements.kql) from Security Logs with locally supplied Management and Other workspace IDs.

## Results

| Workspace | Table | Event rows | Active UTC days | P50 delay (s) | P95 delay (s) | Max delay (s) | Ingest (MB) | Reported billable (MB) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Management | `AzureActivity` | 638 | 7 | 375.5 | 657.5 | 1458.9 | 6.033499 | 0.000000 |
| Management | `SigninLogs` | 56 | 6 | 90.0 | 146.9 | 254.9 | 0.303332 | 0.303332 |
| Other | `AADManagedIdentitySignInLogs` | 1,953 | 7 | 96.2 | 144.6 | 203.6 | 1.918120 | 1.918120 |
| Other | `AADNonInteractiveUserSignInLogs` | 3,191 | 7 | 99.5 | 146.4 | 1781.6 | 16.325893 | 16.325893 |
| Other | `AADServicePrincipalSignInLogs` | 20 | 2 | 97.0 | 128.9 | 130.5 | 0.026637 | 0.026637 |
| Other | `AuditLogs` | 463 | 6 | 293.8 | 571.6 | 762.4 | 0.783954 | 0.783954 |
| Other | `SigninLogs` | 151 | 7 | 89.6 | 138.8 | 209.9 | 0.763042 | 0.763042 |
| Security | `AZKVAuditLogs` | 102 | 3 | 123.9 | 217.3 | 266.8 | 0.189871 | 0.189871 |
| Security | `AzureActivity` | 26 | 2 | 405.8 | 637.4 | 639.8 | 0.264468 | 0.000000 |
| Security | `SentinelAudit` | 4 | 1 | 88.9 | 237.9 | 237.9 | 0.020837 | 0.020837 |
| Security | `SentinelHealth` | 25 | 1 | 96.6 | 192.4 | 245.0 | 0.021258 | 0.000000 |
| Security | `StorageBlobLogs` | 26 | 7 | 72.5 | 117.0 | 122.2 | 0.011458 | 0.011458 |

The API returned all twelve expected route rows. Every sampled event had a usable ingestion timestamp, with zero missing or negative delays. All twelve routes had matching hourly Usage buckets.

| Workspace | Event rows in selected tables | Ingest (MB) | Reported billable (MB) |
| --- | ---: | ---: | ---: |
| Management | 694 | 6.336831 | 0.303332 |
| Other | 5,778 | 19.817646 | 19.817646 |
| Security | 183 | 0.507892 | 0.222166 |

## Interpretation

- **Azure Activity delivery.** P95 was 657.5 seconds in Management and 637.4 seconds in Security. Management covers a broader route and Security's Administrative copy began on December 28. Compare matched copies for route parity. H-07 independently verified all 24 sampled native Administrative events in both workspaces after startup. [H-07 delivery evidence](../reports/threat-hunting/h-07-monitoring-configuration-changes.md#telemetry-delivery-and-gaps)
- **Entra ingestion.** Other's non-interactive sign-in table accounted for 16.325893 MB, about 82% of the reported billable volume on the five selected Entra tables. Its maximum observed latency was 1,781.6 seconds despite a P95 of 146.4 seconds. The service-principal table had events on two UTC dates in this window. [H-05 workload coverage](../reports/threat-hunting/h-05-unusual-service-principal-activity.md)
- **Sentinel and Key Vault.** Sentinel Audit had four events, so the P95 is effectively the observed maximum. Sentinel Health's 192.4-second P95 describes ingestion after the event timestamp. The service-side scheduler timing question documented in H-07 remains open. Key Vault delivered 102 rows on three dates during the fixed week. [H-07 telemetry findings](../reports/threat-hunting/h-07-monitoring-configuration-changes.md#telemetry-delivery-and-gaps)

## Measurement boundaries

Event counts use `TimeGenerated`. Latency is the approximate difference between `ingestion_time()` and `TimeGenerated` for visible, already-ingested records. Active days count UTC dates with at least one visible event. An active-day count measures the observed activity and coverage of the scoped feed. Source events that never arrived require an independent expected-event check. The seven-day percentiles are descriptive. The T-01 operational checks use a separate 24-hour window and minimum sample size. [Azure Monitor ingestion time](https://learn.microsoft.com/en-us/azure/azure-monitor/platform/data-ingestion-time) · [T-01 delay criteria](../evidence/T-01-source-health/README.md#initial-freshness-and-delay-criteria)

Ingest MB comes from the hourly `Usage.Quantity` records in the same fixed window using `StartTime`. The billable column sums the buckets marked billable. Event counts and ingest volume use different time bases and reporting delays. The workspace totals cover the listed tables and include any copies observed in parallel routes. Actual spend requires Cost Management evidence. [Usage table reference](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/usage) · [Previous cost review](../evidence/T-23-phase-02-cost-review/README.md)

The report uses aggregate API output and the reusable query as evidence. Azure configuration was unchanged.

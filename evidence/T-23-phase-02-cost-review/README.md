# T-23 | Phase 02 cost review

Read-only review on 2026-12-27 at approximately 22:06 UTC. The second Entra destination is labeled Other in the cost and usage tables. Cost Management ActualCost is month-to-date, before tax, and based on charges available at readback. Log Analytics Usage is reported ingest volume. The two measurements use different windows and can update independently.

## Budget and reported charges

The budget-alz-security-monthly budget remains EUR 5 monthly across the entire Security subscription, with no dimensions, tags or compound filters. Its effective dates are 2026-12-01 through 2027-11-30. It reported EUR 0 evaluated spend and no forecast. Actual-cost email thresholds are enabled at 50%, 80% and 100% (EUR 2.50, 4.00 and 5.00). The alert list returned zero records. This verifies configuration and observed alert history. A budget sends notifications and does not cap spend. The Management and Other destination subscriptions are outside this budget. See the [previous readback](../T-12-cost-governance/README.md) and [Budget API](https://learn.microsoft.com/en-us/rest/api/consumption/budgets/list?view=rest-consumption-2024-08-01).

| Cost scope | Service reported | Available usage dates | Rows | Actual cost (EUR) |
|---|---|---|---:|---:|
| Security subscription, total | Log Analytics | Dec 20–26 | 7 | 0.000000 |
| Security workspace | Log Analytics | Dec 20–26 | 7 | 0.000000 |
| Management workspace | Log Analytics | Dec 24–27 | 4 | 0.000000 |
| Other Entra workspace | Sentinel | Dec 01–26 | 26 | 0.240965 |

The Security workspace accounts for all seven rows returned at Security subscription scope. It had no separate Sentinel charge line in this response. The Management and Other queries were scoped to their workspace resources. The Other workspace charge is a workspace-level Sentinel total and cannot be attributed solely to the five selected Entra tables from these query dimensions. Month-to-date charges can arrive late and change before invoicing. Initial Management and Other requests were throttled. Read-only retries returned the rows shown. See [Cost Management Query](https://learn.microsoft.com/en-us/rest/api/cost-management/query/usage?view=rest-cost-management-2025-03-01) and [Cost Management data latency](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/understand-cost-mgt-data).

## Ingestion and existing overlap

Usage buckets for the seven complete days from Dec 20 to Dec 26 UTC. The Other destination totals agree with [T-22](../T-22-kql-validation/README.md).

| Destination and table | Total MB | Billable MB |
|---|---:|---:|
| Other SigninLogs | 0.931528 | 0.931528 |
| Other AuditLogs | 1.342263 | 1.342263 |
| Other AADNonInteractiveUserSignInLogs | 17.921131 | 17.921131 |
| Other AADServicePrincipalSignInLogs | 0.026637 | 0.026637 |
| Other AADManagedIdentitySignInLogs | 1.125821 | 1.125821 |
| Other Entra subtotal | 21.347380 | 21.347380 |
| Management SigninLogs | 0.137898 | 0.137898 |
| Management AzureActivity | 5.155454 | 0.000000 |

A separate event-time comparison at the same UTC bounds grouped nonempty SigninLogs.Id values before joining the two destinations. It found 24 shared IDs covering 25 rows and 137,898 bytes marked billable per destination. This confirms existing overlap for this window. The number differs from T-19 because its seven-day sample had different bounds. The measured overlap bytes do not establish an invoice charge or the savings from retiring a route. Project 02 depends on the Management copy for emergency access monitoring. Keep that route in place until any approved migration is verified.

No new Entra or Azure Activity copy was deployed in Phase 02. For the new Security Key Vault diagnostic route, an exploratory Usage check used two complete hourly buckets before deployment (16:00–18:00 UTC) and two after (19:00–21:00 UTC). The earlier interval returned one usage row for 0.002559 MB total and 0 MB billable. The later interval returned no Usage rows at readback. The sample was too small to estimate ongoing audit volume or cost. Compare full days after the ingestion validation recorded in [T-21](../T-21-key-vault-audit-logging/README.md).

## Forecast and budget interpretation

- Other workspace month-end run-rate is approximately EUR 0.29 before tax using EUR 0.240965 over 26 available days multiplied by 31/26. It is an illustrative linear estimate of the reported workspace charge, with only one month of data.
- The observed five Entra tables scale to around 0.09149 GB every 30 days. At the earlier West Europe reference of EUR 5.0955/GB, another copy of that volume would be about EUR 0.47 per 30 days if the meter applied. The sign-in and audit subset alone would be about EUR 0.05. These are incremental scenarios for proposed copies, separate from the observed workspace total. See [ADR 0003](../../docs/decisions/0003-log-routing.md) and [Sentinel billing](https://learn.microsoft.com/en-us/azure/sentinel/billing).
- Security currently reports EUR 0 evaluated against EUR 5. No trustworthy month-end forecast is available for that subscription. No charge conclusion for future Key Vault logging is possible from this snapshot.

## Reviewed portal evidence

| File | Observation |
|---|---|
| 01-security-budget-and-thresholds.png | Reviewed. The Security subscription budget shows EUR 5 monthly, EUR 0 evaluated spend and actual-cost thresholds of 50%, 80% and 100%. The portal rounds the displayed amount for 50% to EUR 3. The exact threshold is EUR 2.50. |
| 02-security-month-to-date-actual-cost.png | Reviewed. The December 2026 Resources view at Security subscription scope shows EUR 0.00 total, a EUR 5 monthly budget and the Security workspace at EUR 0.00. |
| 03-other-workspace-sentinel-actual-cost.png | Reviewed. The December 2026 Resources view shows EUR 0.24 for the other workspace, consistent with the API's EUR 0.240965. The headline total is for the other subscription and is not the workspace amount. The screenshot does not show a service breakdown. The Sentinel attribution comes from the API readback above. |
| 04-security-cost-alert-history.png (optional) | The API already records zero alert records. A separate capture is optional. |

The supplied masks were preserved on all captures. The project owner approved retaining the visible subscription, resource group and workspace labels in capture 03. The unrelated subscription total and daily average are masked. Capture 03 was moved unchanged into this evidence directory.

No Azure settings were changed during the cost review. T-01 and T-21 were completed afterward. See the [Phase 02 completion report](../../docs/phase-02.md#completion-report) for the remaining cost follow-up.

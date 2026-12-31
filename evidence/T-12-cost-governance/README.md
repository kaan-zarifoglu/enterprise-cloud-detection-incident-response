# T-12 | Cost governance baseline

Captured on 2026-12-26. Azure Consumption returned one security-subscription budget, EUR 5 monthly, effective from December 2026 through November 2027, with an empty filter. Actual-spend alerts are enabled at 50%, 80% and 100%, each with an email recipient configured. The owner approved EUR 5 as the Phase 01 monthly limit. Alert delivery remains to be verified.

The Security workspace `Usage` query summed billable usage by data type over 30 days. SecurityRecommendation reported 0.227899 MB and StorageBlobLogs reported 0.060297 MB. This is measured usage volume. The workspace showed no daily cap.

The public Azure Retail Prices API returned EUR 5.0955/GB for the West Europe Sentinel pay-as-you-go Analysis meter. Apply regional contract rates and verify the actual tier before treating the forecast as a bill estimate. See the [cost model](../../docs/phase-01.md#retention-and-cost-governance).

## Post-onboarding cost review

On 2026-12-27 at 16:53 UTC, Azure Consumption returned one active budget named `budget-alz-security-monthly` for `sub-platform-security`. It applies to the whole subscription, has a EUR 5 monthly amount, and is configured from December 2026 through November 2027. Azure reported current spend of EUR 0.00 and returned no forecast. The budget tracks actual spend and sends notifications at or above these thresholds.

| Threshold | Amount | Configuration |
| --- | --- | --- |
| 50% | EUR 2.50 | Enabled, one email recipient |
| 80% | EUR 4.00 | Enabled, one email recipient |
| 100% | EUR 5.00 | Enabled, one email recipient |

The budget has no forecasted notification rules or Action Groups. The Cost Management alert endpoint returned zero records for this subscription. Alert delivery was therefore not observed. Budget notifications do not cap spending. No test alert or configuration change was made.

Cost Management ActualCost for the current calendar month returned seven daily rows, all classified as Log Analytics and assigned to `law-alz-security-weu`. Recorded usage dates ran from 2026-12-20 through 2026-12-26. The sum was EUR 0.00 before tax. The result included no separate Sentinel service line. Cost data for the open month can arrive later. The response does not establish trial eligibility or future charges.

Azure Monitor Logs reported 0.289479 MB of billable usage across StorageBlobLogs and SecurityRecommendation in the rolling 30-day window. Since the Sentinel apply timestamp on 2026-12-26 at 13:43 UTC, the Usage query returned 0.001283 MB of StorageBlobLogs marked billable, most recently at 15:00 UTC on 2026-12-27. The Usage flag and volume describe ingestion. Azure Cost Management supplies the reported charges.

See [Cost Management data latency](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/understand-cost-mgt-data), [cost alert views](https://learn.microsoft.com/en-us/azure/cost-management/cost-mgt-alerts-monitor-usage-spending) and [monitoring Sentinel costs](https://learn.microsoft.com/en-us/azure/sentinel/billing-monitor-costs).

## Reviewed portal evidence

The read-only T-12 review is complete for the budget, configured thresholds and costs reported at the time of review. Alert delivery has not been observed because no cost alert was recorded. The alert-history screenshot is optional because the API readback is already recorded above.

The reviewed budget overview shows the EUR 5 monthly limit, EUR 0.00 evaluated spend and all three Actual cost thresholds at the Security subscription scope. It covers items 01 and 02. The portal rounds the displayed euro amount for the 50% row to EUR 3. The exact configured threshold is 50% of EUR 5, or EUR 2.50.

| File | Portal view and expected evidence |
| --- | --- |
| 01-security-budget-overview.png | Reviewed. Budget, subscription, evaluated spend and all three Actual cost thresholds are visible. |
| Separate alert-threshold screenshot | The reviewed budget overview already shows all three thresholds. |
| 03-security-sentinel-cost-analysis.png | The Cost Analysis Resources view shows the `sub-platform-security` subscription, December 2026, EUR 0.00 total, the EUR 5 monthly budget, and one resource, `law-alz-security-weu`, at EUR 0.00. The separate ActualCost API query above supplies the breakdown by service. |
| `04-security-cost-alert-history.png` (optional) | Open Cost alerts at the same scope. Capture the actual active and dismissed alert counts, if visible. |

Keep subscription name, dates and amounts visible. Mask subscription and billing identifiers, contact addresses, account names and unrelated costs.

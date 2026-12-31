# T-07 | Existing workspace and route verification

Captured 2026-12-26, approximately 11:40-11:44 UTC, using Azure CLI, ARM GET requests and aggregate Azure Monitor Logs queries.

| Check | Sanitized observation |
| --- | --- |
| Context | AzureCloud. The enabled management and security subscriptions have the same tenant. The Azure CLI default was Management. |
| Workspace properties | `rg-alz-security-weu` / `law-alz-security-weu`, West Europe, provisioning succeeded, PerGB2018, workspace permissions required, local authentication disabled. |
| Subscription diagnostic settings | Connectivity, Management, Security and Corp each have one setting with eight Activity Log categories and the Management workspace as the only reported destination. Sandbox returned an empty list. |
| Other route scopes | The Security workspace and readable management groups returned empty diagnostic settings lists. The four intended subscriptions contained zero listed vaults. |
| Entra settings | Sign-in logs route to Management. A second workspace receives audit and several sign-in categories, including the same interactive sign-in category. The second destination is anonymized here. |
| Seven-day `AzureActivity` query | Security returned 0 records. Management returned 627 records from four source subscriptions. Latest Management event was 2026-12-26 11:17:25 UTC. |
| Selected source freshness | Security returned 124 StorageBlobLogs rows and 39 SecurityRecommendation rows in the seven-day query. Management returned 24 SigninLogs rows in the selected-source query. |

The Activity Log query was `AzureActivity | where TimeGenerated >= ago(7d) | summarize Events=count(), SourceSubscriptions=dcount(SubscriptionId), LatestUtc=max(TimeGenerated)`. The source check used a table union and counts by table. No raw event rows were published.

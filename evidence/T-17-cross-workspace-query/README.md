# T-17 | Cross-workspace Activity Log query

On 2026-12-27 the existing Azure CLI operator session queried the Log Analytics API with Security as the request workspace. The query included both the local Analytics table and the Management Analytics table. It returned without a partial error. All times are UTC. The interval is start inclusive and end exclusive.

~~~kusto
let start = datetime(2026-12-20T17:00:00Z);
let finish = datetime(2026-12-27T17:00:00Z);
union
    (AzureActivity
     | where TimeGenerated >= start and TimeGenerated < finish
     | extend Source = "Security"),
    (workspace("<management-workspace-customer-id>").AzureActivity
     | where TimeGenerated >= start and TimeGenerated < finish
     | extend Source = "Management")
| summarize Events=count(), Subscriptions=dcount(SubscriptionId),
    Latest=max(TimeGenerated), BillableBytes=sumif(_BilledSize, _IsBillable =~ "true")
    by Source, CategoryValue
| order by Source asc, CategoryValue asc
~~~

| Source | Category | Events | Distinct subscriptions | Latest UTC | Billable bytes |
|---|---|---:|---:|---|---:|
| Management | Administrative | 285 | 4 | 2026-12-27 16:44:37 | 0 |
| Management | Policy | 113 | 2 | 2026-12-27 12:14:33 | 0 |
| Management | Recommendation | 34 | 4 | 2026-12-27 15:38:02 | 0 |
| Management | ResourceHealth | 10 | 1 | 2026-12-20 22:33:13 | 0 |

No Security rows were returned. The query counts categories and does not establish coverage of specific RBAC or configuration operations. ARM returned one Security Sentinel onboarding state. The Management default onboarding state returned NotFound and its resource group contained zero Sentinel solutions for that workspace. Both AzureActivity tables reported the Analytics plan.

At workspace scope including inherited assignments, Security returned group grants for Log Analytics Data Reader, Microsoft Sentinel Reader and Microsoft Sentinel Responder. Management returned no group grants. This evidence uses the existing operator session. Effective permissions of the Phase 01 SOC identities and scheduled rule execution were not tested.

For SOC acceptance, repeat the query in the Security Logs view with a Reader pilot and a separately authorized Responder test identity. Record the initial result, including authorization errors or partial results. After any approved scope change, repeat with the same identity and confirm that the approved table returns data while an out-of-scope Management table remains inaccessible. Check effective inherited and direct grants as well as group membership. Use the resulting permissions when validating an incident drill-through in the later detection phase.

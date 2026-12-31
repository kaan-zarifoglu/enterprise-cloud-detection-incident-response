# T-20 | Azure Activity Log coverage and access

On 2026-12-27 the operator tested AzureActivity using the Security Logs API context and the existing Management pipeline. The seven-day window was 2026-12-20 17:57:05 UTC to 2026-12-27 17:57:05 UTC, end exclusive. The extended window started 2026-11-27 17:57:05 UTC. The live query restricted results to the four portfolio subscriptions. Sandbox was outside the assessment. Both queries returned without a partial error.

| Subscription | Activity rows in Management | Administrative | Policy | Latest UTC |
|---|---:|---:|---:|---|
| Connectivity | 19 | 11 | 0 | 2026-12-27 15:38:02 |
| Management | 100 | 61 | 28 | 2026-12-27 12:14:33 |
| Security | 54 | 43 | 4 | 2026-12-27 17:45:52 |
| Corp | 278 | 175 | 85 | 2026-12-22 13:39:22 |
| Total | 451 | 290 | 117 | 2026-12-27 17:45:52 |

ARM returned one subscription diagnostic setting per subscription and all four targeted law-alz-management-weu. No selected AzureActivity rows were returned locally in law-alz-security-weu. The 451 Management rows had zero billable bytes. Project 01 retains ownership. Preserve those routes under [ADR 0003](../../docs/decisions/0003-log-routing.md).

| Operation family | 7-day event rows | 30-day event rows | Latest UTC |
|---|---:|---:|---|
| Azure RBAC role assignments or definitions | 32 | 34 | 2026-12-27 16:16:45 |
| Diagnostic settings | 2 | 6 | 2026-12-20 21:37:35 |
| Policy | 117 | 136 | 2026-12-27 17:45:52 |
| Other administrative configuration writes or deletes | 145 | 277 | 2026-12-27 17:45:27 |

The sample includes a successful diagnostic settings write and a successful Key Vault write. These are counts of event records. Start and terminal statuses can occur for the same operation. Use OperationNameValue and ActivityStatusValue together when evaluating a later detection. See the [AzureActivity table reference](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azureactivity).

## SOC access and scheduled-rule boundary

The Security scope lists Sentinel Reader, Sentinel Responder and Log Analytics Data Reader group grants. The Phase 01 Readers group has one direct member and the Responders group has zero. Management returned zero group assignments at workspace scope including inherited grants. The operator query succeeded. In a separate portal run on 2026-12-27 the existing Sentinel Reader pilot opened Logs in law-alz-security-weu and ran the same fixed-window query. The portal reported that the account did not have permission to query the referenced Management workspace. No result rows were displayed. The operator comparison confirms source availability, and the pilot result establishes an authorization gap for the remote workspace. The combined query does not independently verify the pilot's ability to query the local Security table. No Responder test identity is currently assigned.

After the baseline denial, the owner approved a Management grant for AzureActivity only. Keep the local Security read and remote Management table read distinct when evaluating failure. See [T-17](../T-17-cross-workspace-query/README.md) for the initial query and [ADR 0003](../../docs/decisions/0003-log-routing.md) for the scheduled-rule routing decision.

## Screenshot queries

Use Security workspace Logs. Substitute the Management workspace customer ID locally. The first query uses the current pipeline and produces a compact coverage screenshot. It omits subscription identifiers from the output. If additional subscription routes are introduced later, add a filter for the four approved subscription IDs to reproduce the original scope.

~~~kusto
let start = datetime(2026-12-20T17:57:05Z);
let finish = datetime(2026-12-27T17:57:05Z);
union
    (AzureActivity | extend Source = "Security"),
    (workspace("<management-workspace-customer-id>").AzureActivity
     | extend Source = "Management")
| where TimeGenerated >= start and TimeGenerated < finish
| summarize Events = count(), Subscriptions = dcount(SubscriptionId),
    LatestUtc = max(TimeGenerated) by Source, CategoryValue
| order by Source asc, CategoryValue asc
~~~

~~~kusto
let start30d = datetime(2026-11-27T17:57:05Z);
let start7d = datetime(2026-12-20T17:57:05Z);
let finish = datetime(2026-12-27T17:57:05Z);
workspace("<management-workspace-customer-id>").AzureActivity
| where TimeGenerated >= start30d and TimeGenerated < finish
| extend Op = tolower(OperationNameValue)
| extend Family = case(
    Op startswith "microsoft.authorization/roleassignments/"
        or Op startswith "microsoft.authorization/roledefinitions/", "RBAC",
    Op startswith "microsoft.insights/diagnosticsettings/", "Diagnostic settings",
    CategoryValue =~ "Policy" or Op startswith "microsoft.authorization/policy", "Policy",
    CategoryValue =~ "Administrative"
        and (Op endswith "/write" or Op endswith "/delete"), "Configuration",
    "Other")
| where Family != "Other"
| summarize Events7d = countif(TimeGenerated >= start7d),
    Events30d = count(), LatestUtc = max(TimeGenerated) by Family
| order by Family asc
~~~

| File | Show |
|---|---|
| 01-activity-cross-workspace-coverage.png | Security workspace Logs, first query. Keep the Security context, UTC dates and results by category and subscription count visible. |
| 02-activity-operation-families.png | Security workspace Logs, second query. Keep both windows and result rows for RBAC, diagnostic settings, policy and configuration visible. |
| 03-activity-soc-reader-access.png | A separate browser session signed in as the existing SOC Reader pilot. Run the first query. Show the Security context and actual result or authorization error. Record the role in the evidence notes, and mask the identity and identifiers in the capture. |

The three reviewed, redacted captures are linked above. Capture 01 confirms 451 Management event rows and Administrative events from all four subscriptions. Capture 02 matches the four operation-family counts above. Capture 03 shows the pilot running the query in Security and the authorization error for Management.

Save only aggregate results. Mask workspace and subscription IDs in the query editor and any error details before publication. Keep the original time window visible. If it has expired, use a fresh UTC interval and document the new counts separately.

## Approved Reader grant and pilot retest

On 2026-12-27 Azure Resource Manager confirmed the custom role CDIR Management AzureActivity Reader and its assignment to sg-azure-soc-sentinel-readers at the law-alz-management-weu workspace scope. The role definition is assignable within the Management workspace resource group. It provides workspace metadata and query actions plus one table data action. The assignment uses condition version 2.0 with the resource table name required to equal AzureActivity for that data action. Management was verified to require workspace permissions. No Responder assignment, workspace configuration or diagnostic route was changed. The approved grant was initially applied directly via ARM. The existing role definition and assignment were then imported into the Phase 02 remote state at azurerm_role_definition.management_azureactivity_reader and azurerm_role_assignment.soc_readers_management_azureactivity. Terraform fmt and validate passed, and the post-import plan returned no changes (exit code 0). The import changed Terraform state only. See [Microsoft granular RBAC](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/granular-rbac-log-analytics).

Capture 03 retains the original authorization error. After the approved grant, the pilot ran both cases separately in Security Logs:

- Positive case: the pilot returned 451 Management AzureActivity rows in the original window, matching the operator baseline. The breakdown was 290 Administrative, 117 Policy, 34 Recommendation and 10 ResourceHealth rows. Administrative events were visible from all four intended subscriptions.
- Negative case: the pilot returned Events = 0 for Management SigninLogs, with no explicit authorization error. A read-only operator control using the same Security query context, source table, aggregation and UTC interval returned 36 events without a partial error. With the verified AzureActivity-only assignment, the matched comparison confirms that SigninLogs records were not visible to the pilot in this test.

~~~kusto
workspace("<management-workspace-customer-id>").SigninLogs
| where TimeGenerated >= datetime(2026-12-20T17:37:42Z)
    and TimeGenerated < datetime(2026-12-27T17:37:42Z)
| summarize Events = count()
~~~

| File | Show |
|---|---|
| 04-activity-soc-reader-allowed.png | Reviewed. The pilot view shows the original UTC interval and all 451 Management Activity Log events. |
| 05-activity-soc-reader-outside-table-zero-results.png | Reviewed. The pilot view shows Events = 0 for Management SigninLogs in the separate control interval. |

Both redacted retest captures are linked above. The synthetic pilot alias remains visible. The account domain, directory details and workspace identifiers are masked. The Reader pilot retest is complete for the tested investigation path and tables. Responder access and scheduled-rule execution remain outside this result.

The Management workspace returned 290 Administrative events across four subscriptions.

![The Management workspace returned 290 Administrative events across four subscriptions.](screenshots/01-activity-cross-workspace-coverage.png)

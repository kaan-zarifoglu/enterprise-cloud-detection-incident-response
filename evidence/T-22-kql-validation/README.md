# T-22 | KQL validation for Entra and Azure Activity

Phase 02G exercise 1 verifies observed table coverage, event counts and event-time bounds. Run each query separately from the Security workspace Logs view. Use an authorized operator for the Entra query. The existing Reader pilot grant covers Management AzureActivity and excludes Entra sign-in records. See [T-19](../T-19-entra-log-ingestion/README.md) and [T-20](../T-20-azure-activity-access/README.md).

## Entra sign-in and audit

Both tables are read from the same existing source workspace. The query labels each branch before combining them. A fixed UTC interval makes the aggregate comparable with T-19. FirstUtc and LatestUtc are the earliest and latest event times inside that interval.

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | extend LogSource = "SigninLogs"),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | extend LogSource = "AuditLogs")
| where TimeGenerated >= start and TimeGenerated < finish
| summarize Events = count(), FirstUtc = min(TimeGenerated),
    LatestUtc = max(TimeGenerated) by LogSource
| order by LogSource asc
~~~

Operator API readback returned 924 AuditLogs and 192 SigninLogs rows without a partial error. Their latest event times on 2026-12-27 were 16:50:14 UTC and 16:37:05 UTC respectively.

## Azure Activity

Read the known Management pipeline. Group by category and count distinct subscriptions per category. Subscription counts across categories can overlap.

~~~kusto
let start = datetime(2026-12-20T17:57:05Z);
let finish = datetime(2026-12-27T17:57:05Z);
workspace("<management-workspace-customer-id>").AzureActivity
| where TimeGenerated >= start and TimeGenerated < finish
| summarize Events = count(), Subscriptions = dcount(SubscriptionId),
    FirstUtc = min(TimeGenerated), LatestUtc = max(TimeGenerated) by CategoryValue
| order by Events desc, CategoryValue asc
~~~

Operator API readback returned 451 rows without a partial error. The groups were Administrative 290, Policy 117, Recommendation 34 and ResourceHealth 10. The Administrative group had events from four subscriptions. The latest event was 17:45:52 UTC.

## Screenshots and interpretation

| File | Show |
|---|---|
| 01-entra-counts-and-freshness.png | Security Logs context, UTC interval and both source rows with Events, FirstUtc and LatestUtc. |
| 02-activity-counts-and-freshness.png | Security Logs context, UTC interval and category rows including the Subscriptions column. |

Mask workspace IDs in the query editor and account information in the header. Do not expand individual records. Capture only the aggregate. Both captures were reviewed and match the operator readback. Capture 01 shows 924 AuditLogs and 192 SigninLogs. Capture 02 shows 451 AzureActivity rows summed across four category rows. Their originals were moved to the Git-ignored raw/ subfolder because both display workspace IDs in the query editor. Redacted public copies remain pending. When an interval expires from retention, choose a new interval and record it with the new counts.

TimeGenerated is the event timestamp. This exercise does not measure ingestion latency or billable volume. The second exercise below verifies selected schema columns and types. Field population, ingestion latency and usage estimates follow separately. Key Vault and T-21 are deferred. T-01 remains separate.

## Exercise 2 | Observed table schemas

Run from Security Logs using the same authorized access as exercise 1. The operator ran both queries on 2026-12-27. Both returned without partial errors. Each getschema call runs on the original table before combining schemas so that each column keeps its original source and type. Remove the column name filter for a full schema listing.

~~~kusto
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | getschema
     | extend LogSource = "SigninLogs"),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | getschema
     | extend LogSource = "AuditLogs")
| where ColumnName in (
    "TimeGenerated", "Id", "CorrelationId", "UserId", "UserPrincipalName",
    "IPAddress", "AppId", "ResultType", "OperationName", "Result",
    "InitiatedBy", "TargetResources")
| project LogSource, ColumnName, ColumnType
| order by LogSource asc, ColumnName asc
~~~

~~~kusto
workspace("<management-workspace-customer-id>").AzureActivity
| getschema
| where ColumnName in (
    "TimeGenerated", "EventDataId", "CorrelationId", "Caller", "CallerIpAddress",
    "SubscriptionId", "_ResourceId", "OperationNameValue", "CategoryValue",
    "ActivityStatusValue", "Authorization_d", "Claims_d", "Properties_d")
| project ColumnName, ColumnType
| order by ColumnName asc
~~~

| Table | Observed correlation candidates |
|---|---|
| SigninLogs | TimeGenerated (datetime). Id, CorrelationId, UserId, UserPrincipalName, IPAddress, AppId, OperationName and ResultType (string). |
| AuditLogs | TimeGenerated (datetime). Id, CorrelationId, OperationName, Result and ResultType (string). InitiatedBy and TargetResources (dynamic). |
| AzureActivity | TimeGenerated (datetime). EventDataId, CorrelationId, Caller, CallerIpAddress, SubscriptionId, _ResourceId, CategoryValue, OperationNameValue and ActivityStatusValue (string). Authorization_d, Claims_d and Properties_d (dynamic). |

A matching column name and type do not establish shared identifiers across services. Validate field population and the meaning of identifiers before joining. In particular, distinguish Entra event Id from Activity Log EventDataId, compare identity representations and check correlation ID overlap before assuming a common operation.

| File | Show |
|---|---|
| 03-entra-table-schemas.png | Security Logs context and the result columns LogSource, ColumnName and ColumnType for SigninLogs and AuditLogs. |
| 04-activity-table-schema.png | Security Logs context and ColumnName and ColumnType, including the identity, operation, status and resource fields. |

Both schema captures were reviewed. Capture 03 shows all 17 selected schema rows (eight for AuditLogs and nine for SigninLogs). Capture 04 shows all 13 selected AzureActivity columns. Their types match the operator API readback. The captures were moved into the Git-ignored raw/ subfolder because workspace IDs are visible in the editor. Mask those IDs before adding public copies. The queries return column metadata only.

## Exercise 3 | Field population

Both queries were tested from the Security Logs API context on 2026-12-27. No partial errors were returned. The windows are unchanged from exercise 1. Each table has its own denominator. The query checks nonempty values, nonempty nested strings or a nonempty target array. It does not validate field contents or prove that identifiers can be joined across sources. The two audit initiator counts are independent and should not be added as if they were mutually exclusive.

### Entra

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | summarize Total = count(),
         UserId = countif(isnotempty(UserId)),
         UserPrincipalName = countif(isnotempty(UserPrincipalName)),
         IPAddress = countif(isnotempty(IPAddress)),
         AppId = countif(isnotempty(AppId)),
         CorrelationId = countif(isnotempty(CorrelationId)),
         ResultType = countif(isnotempty(ResultType))
     | project LogSource = "SigninLogs", Total,
         Fields = bag_pack("UserId", UserId, "UserPrincipalName", UserPrincipalName,
             "IPAddress", IPAddress, "AppId", AppId,
             "CorrelationId", CorrelationId, "ResultType", ResultType)),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | summarize Total = count(),
         InitiatorUserId = countif(isnotempty(tostring(InitiatedBy.user.id))),
         InitiatorAppId = countif(isnotempty(tostring(InitiatedBy.app.appId))),
         TargetResources = countif(array_length(TargetResources) > 0),
         CorrelationId = countif(isnotempty(CorrelationId)),
         OperationName = countif(isnotempty(OperationName)),
         Result = countif(isnotempty(Result))
     | project LogSource = "AuditLogs", Total,
         Fields = bag_pack("InitiatedBy.user.id", InitiatorUserId,
             "InitiatedBy.app.appId", InitiatorAppId, "TargetResources", TargetResources,
             "CorrelationId", CorrelationId, "OperationName", OperationName, "Result", Result))
| mv-expand kind=array Fields
| project LogSource, Field = tostring(Fields[0]), Filled = tolong(Fields[1]), Total
| extend FilledPct = iff(Total > 0, round(100.0 * Filled / Total, 1), real(null))
| order by LogSource asc, Field asc
~~~

All six tested SigninLogs fields were populated in 192 of 192 rows. In AuditLogs, CorrelationId, OperationName, Result and TargetResources were populated in 924 of 924 rows. InitiatedBy.user.id appeared in 321 of 924 rows (34.7 percent) and InitiatedBy.app.appId in 37 of 924 (4.0 percent). A detection that requires the audit initiator user ID would exclude many observed events.

### Azure Activity

~~~kusto
let start = datetime(2026-12-20T17:57:05Z);
let finish = datetime(2026-12-27T17:57:05Z);
workspace("<management-workspace-customer-id>").AzureActivity
| where TimeGenerated >= start and TimeGenerated < finish
| summarize Total = count(),
    Caller = countif(isnotempty(Caller)),
    CallerIpAddress = countif(isnotempty(CallerIpAddress)),
    CorrelationId = countif(isnotempty(CorrelationId)),
    EventDataId = countif(isnotempty(EventDataId)),
    ResourceId = countif(isnotempty(_ResourceId)),
    SubscriptionId = countif(isnotempty(SubscriptionId)),
    OperationName = countif(isnotempty(OperationNameValue)),
    Status = countif(isnotempty(ActivityStatusValue))
| project Total,
    Fields = bag_pack("Caller", Caller, "CallerIpAddress", CallerIpAddress,
        "CorrelationId", CorrelationId, "EventDataId", EventDataId,
        "_ResourceId", ResourceId, "SubscriptionId", SubscriptionId,
        "OperationNameValue", OperationName, "ActivityStatusValue", Status)
| mv-expand kind=array Fields
| project Field = tostring(Fields[0]), Filled = tolong(Fields[1]), Total
| extend FilledPct = iff(Total > 0, round(100.0 * Filled / Total, 1), real(null))
| order by Field asc
~~~

Caller and CallerIpAddress were populated in 436 of 451 rows (96.7 percent each). _ResourceId was populated in 439 of 451 rows (97.3 percent). The remaining five tested fields were populated in all 451 rows.

| File | Show |
|---|---|
| 05-entra-field-population.png | The two Entra tables with LogSource, Field, Filled, Total and FilledPct. Keep both InitiatedBy rows visible. |
| 06-activity-field-population.png | All eight Activity field rows with Field, Filled, Total and FilledPct. Keep Caller, CallerIpAddress and _ResourceId visible. |

Both field population captures were reviewed and match the API readback. Capture 05 shows all 12 Entra rows and capture 06 shows all eight Activity rows. The App ID field label is truncated in capture 05, but its values and corresponding query expression are visible. Both captures were moved into the Git-ignored raw/ subfolder because workspace IDs remain visible. Redacted public copies are pending.

## Exercise 4 | Ingestion latency

The operator verified both queries from the Security Logs API context on 2026-12-27. The time windows select events by TimeGenerated, as in exercise 1. For each visible record, subtract TimeGenerated from ingestion_time() and convert the timespan to seconds. The ingestion timestamp is approximate. P50, P95 and maximum exclude null and negative measurements, which are counted separately. The query summarizes visible, already ingested events. It cannot measure logs that never arrived. Percentiles summarize these observation windows and do not establish an SLA. See [Azure Monitor log ingestion time](https://learn.microsoft.com/en-us/azure/azure-monitor/platform/data-ingestion-time).

### Entra

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | extend LogSource = "SigninLogs"),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | extend LogSource = "AuditLogs")
| where TimeGenerated >= start and TimeGenerated < finish
| extend DelaySec = (ingestion_time() - TimeGenerated) / 1s
| extend ValidDelaySec = iff(DelaySec >= 0.0, DelaySec, real(null))
| summarize Events = count(),
    Measured = countif(isnotnull(ValidDelaySec)),
    Missing = countif(isnull(DelaySec)),
    Negative = countif(DelaySec < 0.0),
    P50Sec = round(percentile(ValidDelaySec, 50), 1),
    P95Sec = round(percentile(ValidDelaySec, 95), 1),
    MaxSec = round(max(ValidDelaySec), 1)
    by LogSource
| order by LogSource asc
~~~

### Azure Activity

~~~kusto
let start = datetime(2026-12-20T17:57:05Z);
let finish = datetime(2026-12-27T17:57:05Z);
workspace("<management-workspace-customer-id>").AzureActivity
| where TimeGenerated >= start and TimeGenerated < finish
| extend DelaySec = (ingestion_time() - TimeGenerated) / 1s
| extend ValidDelaySec = iff(DelaySec >= 0.0, DelaySec, real(null))
| summarize Events = count(),
    Measured = countif(isnotnull(ValidDelaySec)),
    Missing = countif(isnull(DelaySec)),
    Negative = countif(DelaySec < 0.0),
    P50Sec = round(percentile(ValidDelaySec, 50), 1),
    P95Sec = round(percentile(ValidDelaySec, 95), 1),
    MaxSec = round(max(ValidDelaySec), 1)
    by CategoryValue
| order by CategoryValue asc
~~~

| Group | Events measured | P50 seconds | P95 seconds | Maximum seconds |
|---|---:|---:|---:|---:|
| AuditLogs | 924 | 354.2 | 593.8 | 764.8 |
| SigninLogs | 192 | 94.8 | 148.7 | 240.5 |
| Administrative | 290 | 366.1 | 590.0 | 770.1 |
| Policy | 117 | 374.7 | 931.7 | 1208.5 |
| Recommendation | 34 | 149.5 | 266.4 | 382.8 |
| ResourceHealth | 10 | 652.8 | 759.1 | 759.1 |

There were no missing or negative measurements in this sample. Both queries returned without a partial error. Interpret ResourceHealth percentiles in the context of its ten observed rows.

| File | Show |
|---|---|
| [07-entra-ingestion-latency.txt](07-entra-ingestion-latency.txt) | Verified Entra API results. A matching portal screenshot remains open. |
| 08-activity-ingestion-latency.png | Reviewed. The screenshot shows all four Activity categories, 451 measured events, and zero missing or negative measurements. |

Both captures were moved into the Git-ignored raw/ subfolder because workspace IDs are visible. Capture 08 matches the API event counts, P95 and maximum for all four categories. The portal reported an Administrative P50 of 366.7 seconds, compared with 366.1 seconds in the API sample. Both observations are retained. The other categories match the documented P50 values.

Two local Entra capture attempts were excluded. Both show the Entra latency query in the editor and the previous AzureActivity field population output in Results. The second capture is named 07-entra-ingestion-latency-attempt-02.png. The verified API output is published as the Entra evidence. A valid portal capture can be added as 07-entra-ingestion-latency.png when Results shows AuditLogs and SigninLogs with the latency columns. Keep the UTC window and Security Logs context visible and mask account and workspace identifiers before publication.

## Exercise 5 | Daily ingestion volume

Use the hourly Usage records in the source workspaces. Filter on StartTime for the seven complete UTC days from 2026-12-20 through 2026-12-26. TimeGenerated provides a wider portal query lookback. Quantity is reported in MB. IsBillable is the flag for the reported table usage. The billable total is a volume measurement. Reconcile invoices and benefits in Cost Management. A day without usage rows is absent from the result. See the [Usage schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/usage) and [usage analysis guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/analyze-usage).

### Entra

The query covers the five priority tables in the existing Entra destination. The parallel Management SigninLogs route is outside this calculation. Include that destination separately when calculating tenant-wide ingestion and its duplicate volume.

~~~kusto
let start = datetime(2026-12-20T00:00:00Z);
let finish = datetime(2026-12-27T00:00:00Z);
workspace("<entra-source-workspace-customer-id>").Usage
| where TimeGenerated >= start - 1d and TimeGenerated < finish + 1d
| where StartTime >= start and StartTime < finish
| where DataType in (
    "SigninLogs", "AuditLogs", "AADNonInteractiveUserSignInLogs",
    "AADServicePrincipalSignInLogs", "AADManagedIdentitySignInLogs")
| summarize TotalMB = round(sum(Quantity), 6),
    BillableMB = round(sumif(Quantity, IsBillable == true), 6),
    UsageRows = count()
    by DayUtc = bin(StartTime, 1d)
| order by DayUtc asc
~~~

### Azure Activity

The query measures the AzureActivity table in the Management workspace. Run both queries from Security Logs as an operator with access to Usage at the source. The existing SOC Reader grant covers AzureActivity only and does not provide Usage access.

~~~kusto
let start = datetime(2026-12-20T00:00:00Z);
let finish = datetime(2026-12-27T00:00:00Z);
workspace("<management-workspace-customer-id>").Usage
| where TimeGenerated >= start - 1d and TimeGenerated < finish + 1d
| where StartTime >= start and StartTime < finish
| where DataType == "AzureActivity"
| summarize TotalMB = round(sum(Quantity), 6),
    BillableMB = round(sumif(Quantity, IsBillable == true), 6),
    UsageRows = count()
    by DayUtc = bin(StartTime, 1d)
| order by DayUtc asc
~~~

| File | Show |
|---|---|
| 09-entra-daily-ingestion-volume.png | Reviewed. The selected Entra destination shows seven daily rows. |
| 10-activity-daily-ingestion-volume.png | Reviewed. The Management AzureActivity selection shows seven daily rows. |

Both portal captures were reviewed in place on 2026-12-27. The supplied workspace ID masks were preserved. UsageRows counts usage summaries and does not count individual events. The table below transcribes the visible daily measurements. The totals sum the displayed daily values. The test establishes reported ingestion volume for the selected tables and destinations. Actual charges and other destinations remain outside this check.

| UTC day | Entra total MB | Entra billable MB | Azure Activity total MB | Azure Activity billable MB |
|---|---:|---:|---:|---:|
| 2026-12-20 | 1.205502 | 1.205502 | 3.643327 | 0 |
| 2026-12-21 | 1.559472 | 1.559472 | 0.368116 | 0 |
| 2026-12-22 | 4.668577 | 4.668577 | 0.412307 | 0 |
| 2026-12-23 | 7.615600 | 7.615600 | 0.075737 | 0 |
| 2026-12-24 | 3.982413 | 3.982413 | 0.369390 | 0 |
| 2026-12-25 | 0.756205 | 0.756205 | 0.002677 | 0 |
| 2026-12-26 | 1.559611 | 1.559611 | 0.283900 | 0 |
| **Total** | **21.347380** | **21.347380** | **5.155454** | **0** |

## Exercise 6 | Correlation and identity overlap

The operator verified both queries from the Security Logs API context on 2026-12-27. The two sources use the same seven-day UTC interval. The queries normalize case, exclude empty and zero GUID keys, and deduplicate within each source before comparison. The Activity denominator is repeated per Entra table and should not be added across rows. The output contains aggregate counts only.

### CorrelationId

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
let ActivityKeys = workspace("<management-workspace-customer-id>").AzureActivity
    | where TimeGenerated >= start and TimeGenerated < finish
    | project MatchKey = tolower(CorrelationId)
    | where isnotempty(MatchKey) and MatchKey != "00000000-0000-0000-0000-000000000000"
    | distinct MatchKey;
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "SigninLogs", MatchKey = tolower(CorrelationId)),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "AuditLogs", MatchKey = tolower(CorrelationId))
| where isnotempty(MatchKey) and MatchKey != "00000000-0000-0000-0000-000000000000"
| distinct LogSource, MatchKey
| join kind=leftouter (ActivityKeys | extend FoundInActivity = 1) on MatchKey
| summarize EntraDistinct = count(),
    SharedKeys = countif(FoundInActivity == 1) by LogSource
| extend ActivityDistinct = toscalar(ActivityKeys | count)
| project LogSource, EntraDistinct, ActivityDistinct, SharedKeys
| order by LogSource asc
~~~

### Object ID

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
let ActivityKeys = workspace("<management-workspace-customer-id>").AzureActivity
    | where TimeGenerated >= start and TimeGenerated < finish
    | extend ObjectId = coalesce(
        tostring(Claims_d["http://schemas.microsoft.com/identity/claims/objectidentifier"]),
        tostring(Claims_d.oid))
    | project MatchKey = tolower(ObjectId)
    | where isnotempty(MatchKey) and MatchKey != "00000000-0000-0000-0000-000000000000"
    | distinct MatchKey;
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "SigninLogs", MatchKey = tolower(UserId)),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "AuditLogs", MatchKey = tolower(tostring(InitiatedBy.user.id)))
| where isnotempty(MatchKey) and MatchKey != "00000000-0000-0000-0000-000000000000"
| distinct LogSource, MatchKey
| join kind=leftouter (ActivityKeys | extend FoundInActivity = 1) on MatchKey
| summarize EntraDistinct = count(),
    SharedKeys = countif(FoundInActivity == 1) by LogSource
| extend ActivityDistinct = toscalar(ActivityKeys | count)
| project LogSource, EntraDistinct, ActivityDistinct, SharedKeys
| order by LogSource asc
~~~

| Check | Entra table | Distinct Entra keys | Distinct Activity keys | Shared keys |
|---|---|---:|---:|---:|
| CorrelationId | AuditLogs | 453 | 139 | 0 |
| CorrelationId | SigninLogs | 126 | 139 | 0 |
| Object ID | AuditLogs | 5 | 4 | 2 |
| Object ID | SigninLogs | 7 | 4 | 2 |

Both queries returned without a partial error. No shared CorrelationId values were observed in this window. Object IDs overlapped at the identity level. The two rows are separate comparisons and may include the same identities. Matching identities do not establish that the events refer to the same operation. The identity query tests user object IDs from Entra against object identifier claims on Activity records. Activity claim keys can be absent, and a caller may represent a user or workload. Check tenant context and a relevant time window before making an operational correlation. See [AuditLogs](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/auditlogs) and [AzureActivity](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azureactivity).

| File | Show |
|---|---|
| 11-entra-activity-correlationid-overlap.png | Reviewed. The Security Logs results show 453 distinct AuditLogs keys, 126 distinct SigninLogs keys, 139 distinct Activity keys and zero shared keys in both rows. The crop omits the first query line with the start timestamp. The full common interval is recorded in the query above. |
| 12-entra-activity-objectid-overlap.png | Reviewed. Both UTC bounds and both result rows are visible. The query returned two shared object IDs for each separate Entra-to-Activity comparison. |

Both portal captures were reviewed on 2026-12-27. The aggregates match the operator API readback. The supplied workspace ID masks were preserved and the screenshots were already in this evidence directory.

## Exercise 7 | Sign-in proximity before an Azure change

The operator verified this query from Security Logs on 2026-12-27. It uses the common seven-day interval from exercise 6 for Azure changes and includes one extra hour of sign-in history before the interval. The change population covers successful Administrative write and delete events with an EventDataId. After deduplication, eligible changes must have object and tenant claims. Candidate interactive sign-ins must be successful and match both the object ID and the tenant ID.

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
let Changes = workspace("<management-workspace-customer-id>").AzureActivity
    | where TimeGenerated >= start and TimeGenerated < finish
    | where CategoryValue =~ "Administrative"
    | where OperationNameValue endswith "/write" or OperationNameValue endswith "/delete"
    | where ActivityStatusValue in~ ("Success", "Succeeded")
    | where isnotempty(EventDataId)
    | extend ObjectKey = tolower(coalesce(
        tostring(Claims_d["http://schemas.microsoft.com/identity/claims/objectidentifier"]),
        tostring(Claims_d.oid))),
        TenantKey = tolower(coalesce(
        tostring(Claims_d["http://schemas.microsoft.com/identity/claims/tenantid"]),
        tostring(Claims_d.tid)))
    | summarize arg_max(TimeGenerated, ObjectKey, TenantKey) by EventDataId
    | project ChangeId = EventDataId, ChangeUtc = TimeGenerated, ObjectKey, TenantKey;
let EligibleChanges = Changes
    | where isnotempty(ObjectKey) and isnotempty(TenantKey)
    | where ObjectKey != "00000000-0000-0000-0000-000000000000";
let SuccessfulSignins = workspace("<entra-source-workspace-customer-id>").SigninLogs
    | where TimeGenerated >= start - 60m and TimeGenerated < finish
    | where ResultType == "0" and isnotempty(UserId) and isnotempty(AADTenantId)
    | project SigninUtc = TimeGenerated, ObjectKey = tolower(UserId), TenantKey = tolower(AADTenantId);
let NearestSignin = EligibleChanges
    | join kind=inner SuccessfulSignins on ObjectKey, TenantKey
    | where SigninUtc >= ChangeUtc - 60m and SigninUtc < ChangeUtc
    | summarize LastSigninUtc = max(SigninUtc) by ChangeId;
EligibleChanges
| join kind=leftouter NearestSignin on ChangeId
| extend MinutesBefore = (ChangeUtc - LastSigninUtc) / 1m
| summarize Eligible = count(),
    Within15m = countif(MinutesBefore > 0.0 and MinutesBefore <= 15.0),
    From15To30m = countif(MinutesBefore > 15.0 and MinutesBefore <= 30.0),
    From30To60m = countif(MinutesBefore > 30.0 and MinutesBefore <= 60.0),
    NoMatchWithin60m = countif(isnull(LastSigninUtc))
| extend TotalChanges = toscalar(Changes | count)
| project TotalChanges, Eligible, MissingIdentity = TotalChanges - Eligible,
    Within15m, From15To30m, From30To60m, NoMatchWithin60m
~~~

| Total changes | Eligible | Missing identity | 0-15 minutes | Over 15-30 minutes | Over 30-60 minutes | No match within 60 minutes |
|---:|---:|---:|---:|---:|---:|---:|
| 75 | 75 | 0 | 21 | 9 | 3 | 42 |

Both matching constraints apply before the time test. The query keeps only the nearest prior sign-in per change, then retains eligible changes without a match. One sign-in can precede multiple changes. A shared identity and proximity do not prove that the sign-in produced the change. The source is interactive SigninLogs only. Session reuse, workloads, missing logs and the selected interval can all affect visibility. These results establish investigation candidates, not a detection rule.

The reviewed portal capture 13-entra-signin-before-azure-change.png shows the Security workspace context, both UTC bounds and all seven aggregate columns. The values match the API response, which had no partial error. The supplied mask over the Management workspace ID was preserved. The Entra source workspace ID is still visible on line 20, so the file was moved unchanged to the Git-ignored raw/ subfolder. Mask the remaining ID before adding a public copy.

All four Azure Activity categories had valid latency measurements.

![All four Azure Activity categories had valid latency measurements.](screenshots/08-activity-ingestion-latency.png)

Two object IDs overlapped with Azure Activity in each Entra table. Overlap alone cannot establish causation.

![Two object IDs overlapped with Azure Activity in each Entra table. Overlap alone cannot establish causation.](screenshots/12-entra-activity-objectid-overlap.png)

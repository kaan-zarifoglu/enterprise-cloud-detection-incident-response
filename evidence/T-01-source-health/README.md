# T-01 | Source health

Status: Passed for the tested source-health and SOC Reader query paths. The operator verified Entra sign-in, Entra audit, Azure Activity and Key Vault audit telemetry. The SOC Reader pilot confirmed access to all four intended tables. After deployment of the scoped Entra role assignment, the pilot matched both Entra operator counts and saw zero events in the out-of-scope table, which held 3,795 events for the operator.

## First checks | Events, freshness and delay

Run both queries in Security Logs. Use an authorized operator for both baselines. Repeat the Activity query as the existing SOC Reader pilot. T-20 already established the pilot's Activity access in the earlier fixed window. Keep each result with its actual CheckedAtUtc because this check uses a moving 24-hour window. The existing grant covers Management AzureActivity. The Entra operator result does not establish access to the second Entra destination for the SOC.

### Entra sign-in and audit

~~~kusto
let checkedAt = now();
let start = checkedAt - 24h;
let EntraHealth = union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= start and TimeGenerated < checkedAt
     | project LogSource = "SigninLogs", TimeGenerated, IngestedUtc = ingestion_time()),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= start and TimeGenerated < checkedAt
     | project LogSource = "AuditLogs", TimeGenerated, IngestedUtc = ingestion_time())
| extend DelaySec = (IngestedUtc - TimeGenerated) / 1s
| extend ValidDelaySec = iff(DelaySec >= 0.0, DelaySec, real(null))
| summarize Events = count(), LatestEventUtc = max(TimeGenerated),
    Measured = countif(isnotnull(ValidDelaySec)),
    P95DelaySec = round(percentile(ValidDelaySec, 95), 1) by LogSource;
datatable(LogSource: string) ["SigninLogs", "AuditLogs"]
| join kind=leftouter EntraHealth on LogSource
| project LogSource, Events = coalesce(Events, 0), LatestEventUtc,
    AgeMinutes = round((checkedAt - LatestEventUtc) / 1m, 1),
    Measured = coalesce(Measured, 0), P95DelaySec, CheckedAtUtc = checkedAt
| order by LogSource asc
~~~

### Azure Activity

~~~kusto
let checkedAt = now();
let start = checkedAt - 24h;
workspace("<management-workspace-customer-id>").AzureActivity
| where TimeGenerated >= start and TimeGenerated < checkedAt
| extend DelaySec = (ingestion_time() - TimeGenerated) / 1s
| extend ValidDelaySec = iff(DelaySec >= 0.0, DelaySec, real(null))
| summarize Events = count(), LatestEventUtc = max(TimeGenerated),
    Measured = countif(isnotnull(ValidDelaySec)),
    P95DelaySec = round(percentile(ValidDelaySec, 95), 1)
| project LogSource = "AzureActivity", Events, LatestEventUtc,
    AgeMinutes = round((checkedAt - LatestEventUtc) / 1m, 1),
    Measured, P95DelaySec, CheckedAtUtc = checkedAt
~~~

## Operator observation

| Source | Events in 24 hours | Latest event UTC | Age (minutes) | Valid latency samples | P95 delay (seconds) | Checked UTC |
|---|---:|---|---:|---:|---:|---|
| AuditLogs | 24 | 2026-12-27 18:01:53 | 223.2 | 24 | 670.3 | 2026-12-27 21:45:03 |
| SigninLogs | 17 | 2026-12-27 21:32:28 | 12.6 | 17 | 166.3 | 2026-12-27 21:45:03 |
| AzureActivity | 47 | 2026-12-27 18:35:31 | 189.6 | 47 | 609.0 | 2026-12-27 21:45:05 |

Both API queries returned without a partial error. Age is measured from the latest visible event. P95 estimates the ingestion delay of valid observations. No source-specific freshness threshold was applied in this check. See [T-22](../T-22-kql-validation/README.md) for field population, prior latency, and correlation checks.

A successful query with zero rows in the source window needs a longer lookback and route or source activity review. An authorization error or partial result leaves access or coverage unverified. Separate no activity, missing permission, missing ingestion, unconfigured export and licensing before assigning a failure cause. Check duplicate records and finish the Key Vault and identity access checks before closing T-01. See [T-19](../T-19-entra-log-ingestion/README.md), [T-20](../T-20-azure-activity-access/README.md) and [T-21](../T-21-key-vault-audit-logging/README.md).

## Reviewed portal evidence

| Capture | Source | Events | Latest event UTC | Age (minutes) | Valid latency samples | P95 delay (seconds) | Checked UTC |
|---|---|---:|---|---:|---:|---:|---|
| 01 | AuditLogs | 24 | 2026-12-27 18:01:53 | 224.1 | 24 | 670.3 | 2026-12-27 21:46:01 |
| 01 | SigninLogs | 17 | 2026-12-27 21:32:28 | 13.6 | 17 | 166.3 | 2026-12-27 21:46:01 |
| 02 | AzureActivity, operator | 47 | 2026-12-27 18:35:31 | 191.3 | 47 | 609.0 | 2026-12-27 21:46:51 |
| 03 | AzureActivity, SOC Reader pilot | 47 | 2026-12-27 18:35:31 | 192.7 | 47 | 609.0 | 2026-12-27 21:48:12 |

The portal results confirm Entra source visibility for the operator and Activity visibility for both the operator and SOC Reader pilot. The Activity counts, latest event and P95 match across the two portal runs. Age differs because the checks were taken at different times.

All three files were moved unchanged from T-22, preserving their workspace ID masks. Captures 01 and 02 are linked above. Capture 03 was reviewed again after masking and moved byte-for-byte into this evidence directory. The account domain, directory details and workspace ID are masked. The synthetic pilot alias remains visible.

## Duplicate event ID checks

The operator verified both queries from the Security Logs API context on 2026-12-27. The window is fixed from 2026-12-20 17:37:42 UTC inclusive to 2026-12-27 17:37:42 UTC exclusive. It matches the original Entra route overlap sample. This is separate from the rolling 24-hour source check above. Both queries returned without a partial error.

### Repeated IDs within the selected source tables

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "SigninLogs", EventKey = tostring(Id)),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "AuditLogs", EventKey = tostring(Id)),
    (workspace("<management-workspace-customer-id>").AzureActivity
     | where TimeGenerated >= start and TimeGenerated < finish
     | project LogSource = "AzureActivity", EventKey = tostring(EventDataId))
| summarize Copies = count() by LogSource, EventKey
| summarize Events = sum(Copies),
    MissingIdRows = sumif(Copies, isempty(EventKey)),
    DistinctIds = countif(isnotempty(EventKey)),
    RepeatedIds = countif(isnotempty(EventKey) and Copies > 1),
    ExtraRows = sumif(Copies - 1, isnotempty(EventKey) and Copies > 1)
    by LogSource
| order by LogSource asc
~~~

| Source | Events | Missing ID rows | Distinct IDs | Repeated IDs | Extra rows beyond the first per ID |
|---|---:|---:|---:|---:|---:|
| AuditLogs | 924 | 0 | 566 | 191 | 358 |
| AzureActivity | 448 | 0 | 448 | 0 | 0 |
| SigninLogs | 192 | 0 | 177 | 13 | 15 |

The ID comparison is exact. CorrelationId is excluded because multiple events can belong to one operation. Repeated IDs identify candidates for record-level comparison. This result does not establish that the payloads are identical or quantify duplicate charges. The AzureActivity count differs from the later-ending T-20 window.

### Overlap across the two Entra sign-in routes

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
let Management = workspace("<management-workspace-customer-id>").SigninLogs
    | where TimeGenerated >= start and TimeGenerated < finish
    | where isnotempty(Id)
    | summarize ManagementRows = count() by EventId = Id;
let Other = workspace("<entra-source-workspace-customer-id>").SigninLogs
    | where TimeGenerated >= start and TimeGenerated < finish
    | where isnotempty(Id)
    | summarize OtherRows = count() by EventId = Id;
let Overlap = Management
    | join kind=fullouter Other on EventId
    | extend Coverage = case(
        isnotnull(ManagementRows) and isnotnull(OtherRows), "Both",
        isnotnull(ManagementRows), "Management only", "Other only")
    | summarize DistinctIds = count(),
        ManagementRows = sum(ManagementRows), OtherRows = sum(OtherRows)
        by Coverage;
datatable(Coverage: string) ["Both", "Management only", "Other only"]
| join kind=leftouter Overlap on Coverage
| project Coverage, DistinctIds = coalesce(DistinctIds, 0),
    ManagementRows = coalesce(ManagementRows, 0), OtherRows = coalesce(OtherRows, 0)
| order by Coverage asc
~~~

| Coverage | Distinct IDs | Management rows | Other rows |
|---|---:|---:|---:|
| Both | 35 | 36 | 36 |
| Management only | 0 | 0 | 0 |
| Other only | 142 | 0 | 156 |

Grouping by ID before the join prevents repeated rows from increasing the distinct overlap count. The 35 common IDs confirm the existing overlap documented in [T-19](../T-19-entra-log-ingestion/README.md). Management remains a dependency for Project 02 emergency monitoring. No route changes were made.

| File | Show |
|---|---|
| 04-source-event-id-repeats.png | Reviewed. The fixed UTC interval and all three source rows match the API counts above. The screenshot confirms 191 repeated AuditLogs IDs, 13 repeated SigninLogs IDs and zero repeated AzureActivity IDs. |
| 05-entra-signin-route-overlap.png | Reviewed. The fixed interval and all three coverage groups are visible. Both shows 35 distinct IDs with 36 rows at each destination. Management only shows zero and Other only shows 142 distinct IDs. |

Both reviewed screenshots were already present in this evidence directory. The supplied workspace ID masks and image files were left unchanged. Only aggregates are displayed.

## Initial freshness and delay criteria

These are lab review thresholds. They do not represent a service SLA or guarantee periodic source activity. The operator rechecks them as the baseline grows. Sign-in activity normally occurs more often than directory changes. Administrative activity can be sparse in the lab. Delay targets include headroom over the T-22 observations. A P95 result needs at least ten valid measurements in the last 24 hours for this initial check.

| Source | Latest event age target | 24-hour P95 delay target | Baseline rationale |
|---|---:|---:|---|
| SigninLogs | 6 hours | 300 seconds | Interactive sign-in traffic and a seven-day P95 near 149 seconds. |
| AuditLogs | 12 hours | 900 seconds | Directory changes are intermittent. A prior 24-hour P95 was about 670 seconds. |
| AzureActivity | 24 hours | 1200 seconds | Lab management operations can be quiet. The seven-day Policy category P95 was about 932 seconds. |
| Key Vault AuditEvent (AZKVAuditLogs) | 48 hours | 900 seconds | Sparse lab traffic. The first observed VaultGet took about 267 seconds to ingest. The operator sample below measured a P95 of 217.3 seconds. |

Run this Entra and Azure Activity query from Security Logs using the operator account. The join keeps a row for each expected source when the query succeeds. Freshness uses the latest event found in seven days. The delay check uses events generated in the last 24 hours and valid nonnegative ingestion timestamps. An authorization error or incomplete response invalidates the combined result. Run each source separately to identify the failing leg. The standalone Key Vault query below isolates the local table for the SOC access comparison.

~~~kusto
let checkedAt = now();
let dayStart = checkedAt - 24h;
let weekStart = checkedAt - 7d;
let Criteria = datatable(LogSource: string, MaxAgeHours: real, MaxP95Sec: real)
    ["SigninLogs", 6.0, 300.0, "AuditLogs", 12.0, 900.0, "AzureActivity", 24.0, 1200.0];
let Observed = union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | project LogSource = "SigninLogs", TimeGenerated, IngestedUtc = ingestion_time()),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | project LogSource = "AuditLogs", TimeGenerated, IngestedUtc = ingestion_time()),
    (workspace("<management-workspace-customer-id>").AzureActivity
     | project LogSource = "AzureActivity", TimeGenerated, IngestedUtc = ingestion_time())
| where TimeGenerated >= weekStart and TimeGenerated < checkedAt
| extend DelaySec = (IngestedUtc - TimeGenerated) / 1s
| extend Valid24hDelaySec = iff(TimeGenerated >= dayStart and DelaySec >= 0.0, DelaySec, real(null))
| summarize Events7d = count(), Events24h = countif(TimeGenerated >= dayStart),
    LatestEventUtc = max(TimeGenerated), Measured24h = countif(isnotnull(Valid24hDelaySec)),
    P95DelaySec = percentile(Valid24hDelaySec, 95) by LogSource;
Criteria
| join kind=leftouter Observed on LogSource
| extend Events7d = coalesce(Events7d, 0), Events24h = coalesce(Events24h, 0),
    Measured24h = coalesce(Measured24h, 0), AgeHours = (checkedAt - LatestEventUtc) / 1h
| extend Freshness = case(
    Events7d == 0, "No events in 7d",
    AgeHours > MaxAgeHours, "Review freshness", "Within target"),
    DelayCheck = case(
    Measured24h == 0, "No measurements",
    Measured24h < 10, "Small sample",
    P95DelaySec > MaxP95Sec, "Review delay", "Within target")
| project LogSource, Events24h, Events7d, LatestEventUtc, AgeHours = round(AgeHours, 2),
    MaxAgeHours, Freshness, Measured24h, P95DelaySec = round(P95DelaySec, 1),
    MaxP95Sec, DelayCheck, CheckedAtUtc = checkedAt
| order by LogSource asc
~~~

### Triage

| Observation | Check | Classification |
|---|---|---|
| SOC query denied, partial, or zero while an operator sees expected rows | Compare the same workspace, table and fixed UTC interval using both identities. Review effective grants, including filters that can return zero rows. | Access or scope problem. Do not infer ingestion failure. |
| Operator query succeeds, the native source also shows no matching activity and the route was verified | Inspect the tenant sign-in or audit view, or the relevant subscription Activity Log, for the same scope and interval. | No activity observed. A missing event does not establish a healthy pipeline. |
| Operator can read the table and a matching event is visible in the native source | Verify the diagnostic setting category and destination. Search the destination for the known event within its relevant window, allowing normal delivery time. | Suspect ingestion or routing if the event remains missing. Record the source time and comparison time. |
| Diagnostic setting or category missing, wrong destination or category unavailable | Inspect the route and source eligibility. Verify Entra entitlements if log availability is in doubt. | Unconfigured, misrouted or unavailable source. Keep a licensing issue separate from ingestion. |

Operator readback at 2026-12-27 21:57:26 UTC returned all three sources without a partial error. All had freshness and delay within their respective targets. The 24-hour counts were 22 SigninLogs, 26 AuditLogs and 47 AzureActivity. The corresponding P95 values were 135.9, 670.3 and 609.0 seconds. This status applies to the tested operator query and window.

### Reviewed portal capture

06-source-health-freshness-and-delay.png was reviewed locally. The supplied workspace ID masks and image were left unchanged. The Security Logs capture shows all three sources at 2026-12-27 21:58:42.716 UTC. Freshness and delay checks were within their initial targets for each source.

| Source | Events in 24 hours | Events in 7 days | Latest event age (hours) | Valid latency samples | P95 delay (seconds) |
|---|---:|---:|---:|---:|---:|
| AuditLogs | 26 | 928 | 0.18 | 26 | 670.3 |
| AzureActivity | 47 | 278 | 3.39 | 47 | 609.0 |
| SigninLogs | 22 | 202 | 0.14 | 22 | 135.9 |

The 24-hour counts, latest event timestamps and delay values match the API run. AzureActivity shows 278 seven-day rows in the portal compared with 280 in the earlier API run. Both results use rolling windows and are recorded with their own check time. If a check fails, capture the failing query and the matching comparison for that source without exposing raw records or identifiers.

## Entra Operator and SOC Reader comparison

Run the same query separately as an authorized operator and as the existing SOC Reader pilot from the Security Logs view. Use a private browser session for the pilot and verify the account before running. The fixed interval matches T-19. No role, group membership, workspace setting or diagnostic route changes are part of this test.

~~~kusto
let startUtc = datetime(2026-12-20T17:37:42Z);
let endUtc = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<entra-source-workspace-customer-id>").SigninLogs
     | where TimeGenerated >= startUtc and TimeGenerated < endUtc
     | summarize Events = count(), LatestEventUtc = max(TimeGenerated)
     | extend LogSource = "SigninLogs"),
    (workspace("<entra-source-workspace-customer-id>").AuditLogs
     | where TimeGenerated >= startUtc and TimeGenerated < endUtc
     | summarize Events = count(), LatestEventUtc = max(TimeGenerated)
     | extend LogSource = "AuditLogs")
| project LogSource, Events, LatestEventUtc,
    WindowStartUtc = startUtc, WindowEndUtc = endUtc
| order by LogSource asc
~~~

The operator API readback returned 924 AuditLogs and 192 SigninLogs rows without a partial error. Their latest event times were 2026-12-27 16:50:14 UTC and 16:37:05 UTC respectively. This is the positive data control for the same table, workspace and time interval. The operator portal capture shows the same counts and UTC bounds. The SOC Reader pilot ran the same query from Security Logs and received a resource authorization error with no result table. The positive operator control confirms that source events existed in that interval. The result establishes an access gap for the combined Entra query in the tested context. The combined error does not independently establish each table's effective permission. No permissions were changed.

| File | Show |
|---|---|
| 07-entra-source-access-operator.png | Reviewed. The operator query shows 924 AuditLogs and 192 SigninLogs rows with matching UTC bounds. |
| 08-entra-source-access-soc-reader.png | Reviewed. The pilot ran the same query and the portal reported missing permission to query the referenced resources. No event counts were returned. |

Both captures were already in this evidence directory. The supplied masks were preserved. The workspace and request IDs, account domain and directory details are masked. The synthetic pilot alias remains visible.

## Key Vault source health and SOC Reader comparison

The read-only Azure configuration check verified that the lab vault sends AuditEvent through `diag-kv-cdir-lab-audit` in Dedicated mode to `law-alz-security-weu`. The Analytics table `AZKVAuditLogs` has 30-day retention. [T-21](../T-21-key-vault-audit-logging/README.md) records known control-plane and data-plane events and their independent test evidence.

The existing SOC Readers group has one direct pilot user and an unconditional Microsoft Sentinel Reader assignment at the Security workspace. The role includes workspace query and per-table read actions. ARM reported neither `Protected` for the table nor `DataActionsOnly` for the workspace. The read-only assignments reviewed for the pilot and its security groups at the table, workspace and inherited scopes returned the Sentinel Reader grant. The pilot's matching portal result below confirms effective access to the queried Key Vault events in the Security workspace. The Management AzureActivity grant applies in its own workspace. See [Microsoft Sentinel Reader permissions](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/security#microsoft-sentinel-reader) and [Log Analytics access modes](https://learn.microsoft.com/azure/azure-monitor/logs/manage-access).

Run this exact query in `law-alz-security-weu` → Logs as Operator and in a separate SOC Reader pilot session. Use the range set by the query. The seven-day window ends at 2026-12-28 08:20:00 UTC. Counts and freshness use event time and P95 uses valid nonnegative ingestion delays from the last 24 hours within that fixed window. For later routine source-health checks use `let checkUtc = now();`. Use the same fixed value for identity comparisons.

~~~kusto
let checkUtc = datetime(2026-12-28T08:20:00Z);
let dayStart = checkUtc - 24h;
let weekStart = checkUtc - 7d;
let maxAgeHours = 48.0;
let maxP95Sec = 900.0;
AZKVAuditLogs
| where TimeGenerated >= weekStart and TimeGenerated < checkUtc
| where _ResourceId endswith "/vaults/kv-cdir-example-weu"
| extend DelaySec = (ingestion_time() - TimeGenerated) / 1s
| extend Valid24hDelaySec = iff(TimeGenerated >= dayStart and DelaySec >= 0.0, DelaySec, real(null))
| summarize Events24h = countif(TimeGenerated >= dayStart), Events7d = count(),
    LatestEventUtc = max(TimeGenerated), Measured24h = countif(isnotnull(Valid24hDelaySec)),
    P95DelaySec = percentile(Valid24hDelaySec, 95)
| extend AgeHours = (checkUtc - LatestEventUtc) / 1h
| extend Freshness = case(Events7d == 0, "No events in 7d",
    AgeHours > maxAgeHours, "Review freshness", "Within target"),
    DelayCheck = case(Measured24h == 0, "No measurements", Measured24h < 10, "Small sample",
    P95DelaySec > maxP95Sec, "Review delay", "Within target")
| project LogSource = "AZKVAuditLogs", Events24h, Events7d, LatestEventUtc,
    AgeHours = round(AgeHours, 2), Freshness, Measured24h, P95DelaySec = round(P95DelaySec, 1),
    DelayCheck, WindowStartUtc = weekStart, WindowEndUtc = checkUtc
~~~

| Identity | Events in 24 hours | Events in seven days | Latest event UTC | Latest event age (hours) | Valid latency samples | P95 delay (seconds) | Result |
|---|---:|---:|---|---:|---:|---:|---|
| Operator | 77 | 77 | 2026-12-28 08:15:02.866 | 0.08 | 77 | 217.3 | Freshness and delay within target. The portal aggregates agree with the API baseline, which returned no partial error. |
| SOC Reader pilot | 77 | 77 | 2026-12-28 08:15:02.866 | 0.08 | 77 | 217.3 | Query returned the same aggregate as the operator for the tested vault, table and window. Freshness and delay within target. |

If the pilot is denied or sees zero while the operator still sees rows in the fixed window, investigate effective access and query scope. For a live health check, use a known Key Vault operation and the diagnostic setting readback to distinguish a quiet lab from a delivery issue. A missing event after a known operation warrants investigation once normal delivery time has elapsed. No Azure resource or configuration changes were made for this assessment.

| File | Show |
|---|---|
| 09-key-vault-source-health-operator.png | Reviewed. The Security workspace shows 77 matching Key Vault events and P95 of 217.3 seconds in the fixed comparison window. |
| 10-key-vault-source-health-soc-reader.png | Reviewed. The SOC Reader pilot in the same workspace shows identical counts, latest event UTC and delay measurements for the same fixed window. |

Both portal captures show the window from 2026-12-21 08:20:00 UTC inclusive to 2026-12-28 08:20:00 UTC exclusive. They were already filed under their final names and kept byte-for-byte, preserving the vault-name and account masks. The synthetic pilot alias remains visible. No Azure operations were performed during screenshot review.

## Entra access diagnosis and isolated pilot tests

The read-only Entra diagnostic settings check confirmed that the second workspace, documented as Other in [T-19](../T-19-entra-log-ingestion/README.md), receives both SignInLogs and AuditLogs. Both tables are on the Analytics plan with 30-day retention. The role assignment review found zero active grants for the pilot or its security groups at Other, either Entra table or the inherited scopes returned by Azure. The Microsoft Sentinel Reader grant is scoped to the Security workspace. The assignment on the Management workspace grants table data access only to AzureActivity. This scope gap explains the earlier cross-workspace authorization error. The operator ran both isolated queries from Security Logs successfully. See [Azure Monitor cross-workspace query permissions](https://learn.microsoft.com/azure/azure-monitor/log-query/cross-workspace-query).

Run each query separately from `law-alz-security-weu` → Logs using the SOC Reader pilot session and the time range set in the query. Use the same Other workspace customer ID in both queries and keep the original UTC interval. The public evidence uses a placeholder for that ID.

### SigninLogs

~~~kusto
let startUtc = datetime(2026-12-20T17:37:42Z);
let endUtc = datetime(2026-12-27T17:37:42Z);
workspace("<entra-source-workspace-customer-id>").SigninLogs
| where TimeGenerated >= startUtc and TimeGenerated < endUtc
| summarize Events = count(), LatestEventUtc = max(TimeGenerated)
| extend LogSource = "SigninLogs", WindowStartUtc = startUtc, WindowEndUtc = endUtc
| project LogSource, Events, LatestEventUtc, WindowStartUtc, WindowEndUtc
~~~

### AuditLogs

~~~kusto
let startUtc = datetime(2026-12-20T17:37:42Z);
let endUtc = datetime(2026-12-27T17:37:42Z);
workspace("<entra-source-workspace-customer-id>").AuditLogs
| where TimeGenerated >= startUtc and TimeGenerated < endUtc
| summarize Events = count(), LatestEventUtc = max(TimeGenerated)
| extend LogSource = "AuditLogs", WindowStartUtc = startUtc, WindowEndUtc = endUtc
| project LogSource, Events, LatestEventUtc, WindowStartUtc, WindowEndUtc
~~~

| Table | Operator events | Latest event UTC | Pilot outcome | Evidence |
|---|---:|---|---|---|
| SigninLogs | 192 | 2026-12-27 16:37:05 | Resource authorization error. No result rows returned. | 11-entra-signin-access-soc-reader.png |
| AuditLogs | 924 | 2026-12-27 16:50:14 | Resource authorization error. No result rows returned. | 12-entra-audit-access-soc-reader.png |

Both operator controls returned without partial errors. Both reviewed pilot captures show the Security Logs view, the isolated table query and the same fixed window from 2026-12-20 17:37:42 UTC inclusive to 2026-12-27 17:37:42 UTC exclusive. Each shows the portal message “You don't have permissions to query this resource.” The matching operator controls establish data availability for both tables in that window. The separate errors confirm the pilot's access gap for both cross-workspace queries.

The images were already filed under their final names and kept byte-for-byte, preserving the workspace, account-domain and request-ID masks. The synthetic pilot alias remains visible. No Azure operations were performed during screenshot review.

### Planned Entra SOC Reader access

Terraform planned one workspace-level Log Analytics Data Reader assignment for the existing SOC Readers group at the Entra source workspace. The built-in role provides workspace metadata, query and table data read permissions. The ABAC version 2.0 condition restricts the table data read action to the exact names SigninLogs and AuditLogs. The target workspace was checked against the Entra diagnostic route and the operator query. In the saved plan the assignment was the only managed resource change. Formatting and validation passed. Plan summary was one to add, zero to change and zero to destroy. See [stack configuration](../../terraform/stacks/02-log-onboarding/soc_entra_rbac.tf).

Screenshot 13 was reviewed in place and kept byte-for-byte. The sanitized summary shows one creation, zero changes and zero deletions, the assignment to the SOC Readers group, the Log Analytics Data Reader role and the condition listing SigninLogs and AuditLogs. Saved plans and unredacted output remain local.

### Approved deployment and pilot retest

The owner approved apply of the Entra SOC Reader assignment on 2026-12-28. The regenerated plan matched the reviewed workspace, principal, role and exact ABAC expression. The apply reported one added, zero changed and zero destroyed. ARM confirmed the Log Analytics Data Reader assignment to the SOC Readers group at the Entra source workspace with condition version 2.0 and the exact SigninLogs and AuditLogs table allowlist. The post-apply plan returned no changes. The reviewed portal retest below confirms effective pilot access for both tables.

In a new portal session signed in as the pilot, open `law-alz-security-weu` → Logs and use the time range set in the query. Repeat the two isolated Entra queries above. Use the same fixed window and workspace for the negative control below. The operator negative control returned 3,795 events with the latest at 2026-12-27 17:37:12 UTC. Treat a pilot authorization error or zero events on that table as the expected negative outcome when both allowed tables return their expected counts.

~~~kusto
let startUtc = datetime(2026-12-20T17:37:42Z);
let endUtc = datetime(2026-12-27T17:37:42Z);
workspace("<entra-source-workspace-customer-id>").AADNonInteractiveUserSignInLogs
| where TimeGenerated >= startUtc and TimeGenerated < endUtc
| summarize Events = count(), LatestEventUtc = max(TimeGenerated)
| extend LogSource = "AADNonInteractiveUserSignInLogs", WindowStartUtc = startUtc, WindowEndUtc = endUtc
| project LogSource, Events, LatestEventUtc, WindowStartUtc, WindowEndUtc
~~~

| Table | Operator events | Pilot events | Latest pilot event UTC | Reviewed capture |
|---|---:|---:|---|---|
| SigninLogs | 192 | 192 | 2026-12-27 16:37:05.555 | 14-entra-signin-soc-reader-allowed.png |
| AuditLogs | 924 | 924 | 2026-12-27 16:50:14.568 | 15-entra-audit-soc-reader-allowed.png |
| AADNonInteractiveUserSignInLogs | 3,795 | 0 | Empty | 16-entra-noninteractive-soc-reader-outside-scope.png |

All three captures show the Security Logs view and the fixed window from 2026-12-20 17:37:42 UTC inclusive to 2026-12-27 17:37:42 UTC exclusive. The pilot matched the operator counts for both allowed tables. The out-of-scope query returned an aggregate row with zero events, an empty latest-event timestamp and no visible authorization banner. The populated operator control for the same table and window confirms that the out-of-scope records were hidden from the pilot in the tested query context.

The images were already filed under their final names and kept byte-for-byte, preserving the workspace ID and account masks. The synthetic pilot alias remains visible. No Azure operations were performed during screenshot review.

The planned SOC Reader grant limits Entra access to SigninLogs and AuditLogs.

![The planned SOC Reader grant limits Entra access to SigninLogs and AuditLogs.](screenshots/13-entra-soc-reader-terraform-plan.png)

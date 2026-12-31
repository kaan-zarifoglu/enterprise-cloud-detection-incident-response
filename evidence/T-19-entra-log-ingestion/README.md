# T-19 | Microsoft Entra log ingestion and route reuse

Assessment performed on 2026-12-27. The observation window was 2026-12-20 17:37:42 UTC inclusive to 2026-12-27 17:37:42 UTC exclusive. Management is the existing central workspace. Other is the anonymized second destination. All queries ran under the existing operator session. No Azure configuration changes were made.

## Route and ingestion checks

ARM returned two tenant diagnostic settings. Both target Log Analytics only. Management exports SignInLogs. Other exports all five priority categories. The selected tables returned zero rows in Security for this window. The aggregation responses returned without partial errors.

| Category | Table | Destination | Rows | Latest event UTC | Billable bytes |
|---|---|---|---:|---|---:|
| SignInLogs | SigninLogs | Management | 36 | 2026-12-27 16:37:05 | 196,482 |
| SignInLogs | SigninLogs | Other | 192 | 2026-12-27 16:37:05 | 963,620 |
| AuditLogs | AuditLogs | Other | 924 | 2026-12-27 16:50:14 | 1,362,771 |
| NonInteractiveUserSignInLogs | AADNonInteractiveUserSignInLogs | Other | 3,794 | 2026-12-27 17:36:52 | 19,196,061 |
| ServicePrincipalSignInLogs | AADServicePrincipalSignInLogs | Other | 20 | 2026-12-24 15:07:09 | 26,637 |
| ManagedIdentitySignInLogs | AADManagedIdentitySignInLogs | Other | 1,339 | 2026-12-27 17:29:23 | 1,314,572 |

No RiskyUsers or UserRiskEvents route or rows were observed. Keep these optional sources pending a use case and entitlement review. Tenant plans observed in [T-16](../T-16-log-source-inventory/README.md) do not establish licensing for individual users. See [Microsoft Entra streaming categories](https://learn.microsoft.com/entra/identity/monitoring-health/concept-diagnostic-settings-logs-options).

## Reuse decision

Use Other as the proposed source of both interactive sign-in and audit records for Project 03. The Security-context operator query returned the same 192 and 924 rows. Use a single workspace reference per Entra category in routine queries. Preserve the Management sign-in route while Project 02 relies on it for emergency-account alerting.

The grouped full outer join of nonempty SigninLogs.Id values found 35 shared IDs, 142 Other-only IDs and zero Management-only IDs in this window. The overlapping records contributed 196,482 billable bytes at each destination. This sample establishes overlap and relative observed coverage. It does not establish historical completeness or invoice amounts. Reuse adds no ingestion and leaves the existing overlap in place. Removing it requires identifying both export owners, reviewing downstream consumers and licensing, and validating the emergency alert during an approved migration.

Other has one Sentinel onboarding state and is in a different subscription from Security. It meets the observed Sentinel onboarding prerequisite for referencing its tables in a Security scheduled rule. Cross-subscription rule author access remains a runtime dependency. The operator query does not validate effective Reader, Responder or rule identity access. The Other workspace listing showed zero group role assignments at workspace and inherited scopes. Confirm ownership and approve scoped access to SigninLogs and AuditLogs for the intended SOC identities, then test access using those identities. Validate scheduled rule execution in the later detection phase. See [ADR 0003](../../docs/decisions/0003-log-routing.md) and [Microsoft scheduled rule requirements](https://learn.microsoft.com/en-us/azure/sentinel/extend-sentinel-across-workspaces-tenants).

## Queries for screenshots

In the Security workspace Logs view, substitute workspace customer IDs locally. Use the fixed observation window to reproduce the sample while it remains within retention. If rerunning later, set a new UTC window and label it in the screenshot rather than comparing live counts as if the windows were identical.

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
union
    (workspace("<other-workspace-customer-id>").SigninLogs | extend Source="SigninLogs"),
    (workspace("<other-workspace-customer-id>").AuditLogs | extend Source="AuditLogs")
| where TimeGenerated >= start and TimeGenerated < finish
| summarize Events=count(), LatestUtc=max(TimeGenerated) by Source
| order by Source asc
~~~

~~~kusto
let start = datetime(2026-12-20T17:37:42Z);
let finish = datetime(2026-12-27T17:37:42Z);
let mgmt = workspace("<management-workspace-customer-id>").SigninLogs
| where TimeGenerated >= start and TimeGenerated < finish and isnotempty(Id)
| summarize MgmtBytes=sumif(_BilledSize, _IsBillable =~ "true") by Id
| extend InMgmt=1;
let other = workspace("<other-workspace-customer-id>").SigninLogs
| where TimeGenerated >= start and TimeGenerated < finish and isnotempty(Id)
| summarize OtherBytes=sumif(_BilledSize, _IsBillable =~ "true") by Id
| extend InOther=1;
mgmt
| join kind=fullouter other on Id
| extend Coverage=case(InMgmt == 1 and InOther == 1, "Both",
                       InMgmt == 1, "Management only", "Other only")
| summarize EventIds=count(), ManagementBytes=sum(MgmtBytes),
            OtherBytes=sum(OtherBytes) by Coverage
| order by Coverage asc
~~~

## Screenshot checklist

The cross-workspace counts are shown below with both workspace IDs masked. Routing configuration captures remain private.

| File | Portal view and what to show |
|---|---|
| 01-entra-route-management.png | Reviewed privately. Shows SignInLogs selected and the Management destination. |
| 02-entra-route-other.png | Reviewed. All five categories and the Log Analytics destination are visible. Mask the diagnostic setting name, subscription label and workspace name before publishing. |
| 03-security-cross-workspace-entra-counts.png | Reviewed. Security context and fixed UTC window are visible, with 924 AuditLogs and 192 SigninLogs. Both workspace IDs are masked. |
| 04-entra-signin-route-overlap.png | Reviewed. Shows 35 shared IDs, 142 Other-only IDs and 196,482 bytes per destination for the overlap. Mask both workspace IDs in the query editor. |

Mask tenant, subscription and workspace IDs, personal identifiers and any identifying name of Other in query text, portal headers or output. Keep categories, UTC dates and aggregate values visible. Do not capture raw user events. Add a separate SOC screenshot after the intended identities are authorized and tested, with the identity itself redacted.

The cross-workspace query returned 924 audit events and 192 sign-ins.

![The cross-workspace query returned 924 audit events and 192 sign-ins.](screenshots/03-security-cross-workspace-entra-counts.png)

# T-16 | Phase 02A log source inventory

Read-only snapshot on 2026-12-27 UTC. Rolling seven days per query. Scope covers four landing zone subscriptions, the two platform workspaces and the additional Entra destination (Other). Sandbox excluded. No SOC impersonation, deployment or test traffic. This inventory does not pass T-01.

## DONE

ARM returned one subscription diagnostic setting each for Connectivity, Management, Security and Corp, all targeting Management. Each enables Administrative, Security, ServiceHealth, Alert, Recommendation, Policy, Autoscale and ResourceHealth. Both platform workspaces returned zero settings on the workspace itself. These settings describe workspace diagnostics, not inbound routes. Security returned zero Sentinel data connectors.

Management means law-alz-management-weu. Security means law-alz-security-weu. Bytes are sums of _BilledSize for observed events. Billable flags describe metering, not invoice amounts. Latest timestamps are UTC, rounded down to minutes on Dec 27 unless specified.

| Log source | Log category | Destination workspace | Target table | Current status | Ingestion volume (bytes) | Cost impact | Terraform owner | Required action | Detection use case |
|---|---|---|---|---|---:|---|---|---|---|
| Activity | Eight categories above | Management | AzureActivity | DONE 442 rows, 4 subscriptions, 16:44 | 4,121,824 | 0 billable bytes | Project 01 / 02-management | Verify SOC access and category coverage | RBAC and policy changes |
| Entra | SignInLogs | Management | SigninLogs | NEEDS REVIEW 36 rows, 16:37 | 196,482 | Billable, overlap | Unknown | Preserve emergency alert dependency | Emergency sign-in |
| Entra | SignInLogs | Other | SigninLogs | NEEDS REVIEW 192 rows, 16:37 | 963,620 | Billable, overlap | Unknown | Identify owner and consumers | Authentication anomalies |
| Entra | AuditLogs | Other | AuditLogs | DONE 924 rows, 16:50 | 1,362,771 | Billable | Unknown | Verify authorized reuse | Directory role changes |
| Entra | NonInteractiveUserSignInLogs | Other | AADNonInteractiveUserSignInLogs | DONE 3,788 rows, 17:02 | 19,163,235 | Billable, largest source | Unknown | Review volume | Silent sign-ins |
| Entra | ServicePrincipalSignInLogs | Other | AADServicePrincipalSignInLogs | DONE 20 rows, Dec 24 15:07 | 26,637 | Billable | Unknown | Check expected cadence | Application access |
| Entra | ManagedIdentitySignInLogs | Other | AADManagedIdentitySignInLogs | DONE 1,335 rows, 17:09 | 1,310,640 | Billable | Unknown | Verify authorized reuse | Workload access |
| Entra | RiskyUsers / UserRiskEvents | None observed | AADRiskyUsers / AADUserRiskEvents | MISSING optional routes | No rows observed | Unpriced | None identified | Check entitlements and need | Identity risk |
| Key Vault | AuditEvent | None | AZKVAuditLogs or AzureDiagnostics | MISSING source | No rows observed | Unpriced | None identified | Assess lab vault in 02F | Denied secret access |

## MISSING

No vaults returned in any of the four subscriptions. Vault diagnostic settings are therefore inapplicable. Security returned only Usage in the selected union. No direct Activity or Entra route to Security was found. This does not establish a need for a second copy.

## NEEDS REVIEW

- A separate inner join of nonempty SigninLogs.Id values after grouping by Id in each destination returned **35 shared IDs**, with 196,482 bytes on each side. The row counts and distinct key counts differ. Do not equate matches with an invoice or infer why history differs. Project 02 stack 09-security-monitoring consumes Management sign-ins for emergency accounts and explicitly disclaims export ownership. No Entra export declaration was identified in the three projects. Confirm external ownership before changing either route.
- Security group assignments included Log Analytics Data Reader, Microsoft Sentinel Reader and Microsoft Sentinel Responder. No group assignments appeared in the corresponding Management or Other scope listings including inherited assignments. Effective SOC access remains untested. The operator join proves Management-to-Other access only. Project 03 stack 01 owns Sentinel and its scoped SOC grants. See [T-07](../T-07-existing-workspace/README.md) for prior state attribution.
- Graph subscribedSkus showed successfully provisioned AAD_PREMIUM and AAD_PREMIUM_P2 service plans. Check user coverage and P2 requirements for full risk detail before considering optional exports. Tenant provisioning alone does not establish individual entitlement. See [Microsoft streaming categories](https://learn.microsoft.com/entra/identity/monitoring-health/concept-diagnostic-settings-logs-options) and [licensing](https://learn.microsoft.com/entra/fundamentals/licensing).
- Usage.Quantity totals in MB (billable MB in parentheses) were Management 4.208230 (0.184739), Other 22.598826 (22.598826), Security 0.122060 (0.122060). Latest Usage timestamps were 14:00, 15:00 and 15:00 respectively. Usage buckets lag event data. The [T-12](../T-12-cost-governance/README.md) EUR 5 Security budget with 50/80/100 percent alerts does not establish coverage of external destinations. No new spend approved.
- ARM table listings returned 701 Management, 861 Other and 872 Security entries. All three workspace defaults were 30 days. AzureActivity reported 90 days, selected Entra and AZKVAuditLogs tables 30 days. AzureDiagnostics was absent from the returned lists. Table existence does not demonstrate activity.

## Collection method

Read subscription and workspace diagnosticSettings, Microsoft.aadiam diagnosticSettings, vaults, workspace tables, SecurityInsights dataConnectors, group role assignments and Graph subscribedSkus. Run the following separately in each workspace. Fuzzy union permits unavailable tables, so missing rows require independent route and permission checks. Keep raw records and workspace IDs private.

~~~kusto
union isfuzzy=true withsource=Src SigninLogs, AuditLogs, AADNonInteractiveUserSignInLogs,
    AADServicePrincipalSignInLogs, AADManagedIdentitySignInLogs, AADRiskyUsers,
    AADUserRiskEvents, AzureActivity, AZKVAuditLogs,
    (AzureDiagnostics | where ResourceProvider == 'MICROSOFT.KEYVAULT'), Usage
| where TimeGenerated > ago(7d)
| summarize Events=count(), Latest=max(TimeGenerated), Bytes=sum(_BilledSize),
    Billable=sumif(_BilledSize, _IsBillable =~ 'true'), Subs=dcount(SubscriptionId),
    UsageMB=sum(Quantity), PaidMB=sumif(Quantity, IsBillable == true) by Src
~~~

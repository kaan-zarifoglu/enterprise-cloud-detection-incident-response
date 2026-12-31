# Phase 02 | Log onboarding

## Completion report

Completed on 2026-12-28. The lab has verified telemetry for Entra sign-in and audit, Azure Activity and Key Vault audit. The SOC Reader pilot can query all four intended tables from Security Logs.

| Acceptance check | Result and evidence |
|---|---|
| Source inventory and routing decision | Entra uses the existing workspace documented as Other. Azure Activity stays in Management. The lab Key Vault sends AuditEvent to Security in Dedicated mode. Phase 02 added no duplicate Entra or Azure Activity routes. The existing Management Entra sign-in export still serves the emergency alert. [T-16](../evidence/T-16-log-source-inventory/README.md), [ADR 0003](decisions/0003-log-routing.md), [T-19](../evidence/T-19-entra-log-ingestion/README.md) |
| Source health and observed schemas | T-01 passed the operator and SOC Reader checks for the tested query paths. T-22 records the Entra and Activity schema, field population, ingestion latency and volume. The Key Vault schema readback below completes the source inventory for detection development. [T-01](../evidence/T-01-source-health/README.md), [T-22](../evidence/T-22-kql-validation/README.md) |
| Scoped SOC access | The Management grant exposed AzureActivity and hid the populated SigninLogs control from the pilot. The Entra grant exposed 192 SigninLogs and 924 AuditLogs events, matching the operator. The pilot saw zero AADNonInteractiveUserSignInLogs events while the operator saw 3,795. The local Security AZKVAuditLogs check returned 77 events for both identities. [T-17](../evidence/T-17-cross-workspace-query/README.md), [T-20](../evidence/T-20-azure-activity-access/README.md), [T-01 retest](../evidence/T-01-source-health/README.md#approved-deployment-and-pilot-retest) |
| Key Vault delivery and cleanup | AZKVAuditLogs recorded successful VaultGet and both HTTP 200 and RBAC-denied HTTP 403 SecretGet events. The temporary clients and grants were removed. The dummy secret was soft-deleted through the Private Endpoint. The lab vault, audit route, Private Endpoint and DNS remain in service. [T-18](../evidence/T-18-lab-vault-deployment/README.md), [T-21](../evidence/T-21-key-vault-audit-logging/README.md) |
| Cost baseline | T-23 recorded a EUR 5 Security subscription budget, EUR 0 evaluated Security spend at the check and separately measured Sentinel cost at the Entra destination. Track ongoing Key Vault audit and Private Endpoint cost as full-day usage and billing data accrue. [T-23](../evidence/T-23-phase-02-cost-review/README.md) |
| Terraform convergence | The final stack run passed `terraform fmt -check` and `terraform validate`. The Azure-backed `terraform plan -detailed-exitcode` returned `No changes` with exit code 0. Remote state included both SOC assignments, the lab vault, its diagnostic setting and the three Private Link and DNS resources. The temporary Terraform probe addresses were absent. [Log onboarding stack](../terraform/stacks/02-log-onboarding/README.md) |

### Key Vault schema readback

The operator used `getschema` on `AZKVAuditLogs` in the Security workspace at closeout. The query returned column metadata.

| Type | Observed columns |
|---|---|
| datetime | TimeGenerated |
| string | _ResourceId, OperationName, ResultType, RequestUri, CorrelationId |
| int | HttpStatusCode |
| bool | IsRbacAuthorized, IsAddressAuthorized |
| dynamic | Identity |

T-21 supplies the operation and status examples for T-04. Phase 03 will validate caller identity extraction from `Identity` for the intended correlation.

## Phase 03 handover

Start with [T-02](control-mapping.md), a versioned query for a successful interactive pilot sign-in with a failed sign-in as the negative control. Add a separate KQL file per signal and record the time window, entity mapping and test criteria. T-03 and T-04 cover the lab-vault role grant and dummy-secret read. For T-05 compare the sign-in object ID with the grant recipient and vault caller, keep the granting actor separate, and check matching vault scope and event order within the initial 30-minute test window.

The Reader tests cover interactive Logs queries. Scheduled rule execution across subscriptions and any additional Responder source access need separate validation. Management currently lacks Sentinel onboarding. Before deploying a scheduled rule that depends on its Activity Logs, resolve the source route and rule eligibility under [ADR 0003](decisions/0003-log-routing.md). Keep [evidence sanitization](../SECURITY.md) in the publication review. Some T-22 portal captures still have private originals with reviewed text evidence available for the relevant results.

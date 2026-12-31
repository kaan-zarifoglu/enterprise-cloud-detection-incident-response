# Phase 03 | Detection engineering

## Portfolio closeout

**Status: Detection engineering documented for the portfolio. Positive live validation pending.**

T-05 correlates an interactive Entra sign-in, a Key Vault Secrets User assignment and an HTTP 200 `SecretGet` for the same pilot and tenant within 30 minutes. The rule uses Security's local `AzureActivity` for the role assignment. The existing Management Activity route was retained.

| Evidence | Result |
| --- | --- |
| Standalone signals | T-02 found the pilot sign-in. T-03 verified a temporary Reader grant through the Security Activity route and confirmed its removal. T-04 verified the caller and the HTTP 200 and 403 outcomes for the test secret. [Signal evidence](../evidence/README.md#phase-03) |
| T-05 correlation | Three positive synthetic scenarios matched and all 20 negative scenarios were excluded. Historical telemetry contained one grant-to-read pair and zero complete pilot chains. [T-05 correlation evidence](../evidence/T-05-identity-to-secret/README.md) |
| Sentinel deployment and runtime | Terraform deployed T-05 to Security in a disabled state. Sentinel Audit recorded rule changes. The final read-only follow-up on 2026-12-30 recorded three successful scheduled runs, zero matches, zero alerts and zero linked incidents. Readback confirmed T-05 was disabled and the temporary Project 01 rule was absent. [Runtime verification](../tests/detections/t-05-sentinel-runtime.md) |
| Offline alert, incident and cleanup | One prepared synthetic match produced one Medium alert and one linked incident in the local model. Both HTTP 403 controls were excluded. The model verified grant and test-resource removal, a recoverable soft-deleted secret and zero changes on a second cleanup. [Reproducible simulation](../evidence/T-05-identity-to-secret/README.md#offline-alert-incident-and-cleanup-simulation) |

The positive live test awaits an approved private client path. Its acceptance evidence includes one scheduled positive match linked to the actual Sentinel alert and incident, followed by verified cleanup and a disabled rule. The T-03 live failed-write control and the diagnosis of delayed scheduler records also remain open. [Live runbook](../tests/detections/t-05-live-runbook.md)

## Validation detail

Phase 03A assesses source and deployment readiness. T-02 passed query, synthetic and live operator validation as a standalone sign-in signal. See the [T-02 test contract](../tests/detections/t-02-successful-interactive-pilot-sign-in.md) and [validation record](../evidence/T-02-successful-interactive-pilot-sign-in/README.md).

T-03 resolved three historical lab role assignments at secret scope. A later temporary Reader grant to the T-02 pilot matched in Security's local `AzureActivity` table with the correct role and vault scope. ARM verified its removal. The live lab-scoped failed-write control remains open. See the [T-03 validation record](../evidence/T-03-lab-key-vault-role-assignment/README.md).

T-04 returned the historical HTTP 200 read and excluded the HTTP 403 read for the same dummy secret. Its caller and directory matched the recipient of the earlier T-03 Key Vault Secrets User grant. See the [T-04 validation record](../evidence/T-04-lab-key-vault-secret-get/README.md).

T-05 passed three positive and 20 negative end-to-end synthetic scenarios. The live query returned one grant-to-read pair and zero complete sequences. The pair belongs to the historical managed identity and has no matching T-02 pilot sign-in. The [live runbook](../tests/detections/t-05-live-runbook.md) defines prerequisites and cleanup for the remaining pilot test. See the [T-05 validation record](../evidence/T-05-identity-to-secret/README.md).

The live exercise requires approved client egress and verified Administrative Activity coverage.

## Readiness assessment

| Status | Area | Finding |
| --- | --- | --- |
| DONE | Interactive access and Analytics tables | The operator read all four intended tables. Phase 02 verified Security-context queries and the SOC Reader pilot's scoped access, including table visibility controls. [T-01](../evidence/T-01-source-health/README.md), [T-17](../evidence/T-17-cross-workspace-query/README.md), [T-20](../evidence/T-20-azure-activity-access/README.md) |
| DONE | Source fields, freshness and delay baseline | The source types and initial field population are documented below. Live aggregate samples reached the T-01 minimum for the four populated tables. |
| DONE | Security rule and template inventory | Before T-05 deployment, ARM listed one Fusion record and zero scheduled rules in each of Security and Other. The Security template listing returned 477 records: 468 Scheduled, eight MicrosoftSecurityIncidentCreation, one Fusion. [Current rule inventory](phase-04.md#04a--readiness-assessment) |
| DONE | AzureRM support | The installed 5.0.0 provider exposes the scheduled-rule resource and the configuration blocks listed below. |
| DONE | Ownership boundary | Phase 03 targets custom rules in Security. Phase 01 owns Sentinel onboarding. Phase 02 owns scoped reader grants and the lab Key Vault diagnostic setting. Project 01 owns the workspaces and existing Activity routes. Project 02 depends on the Management sign-in export. [ADR 0002](decisions/0002-sentinel-ownership.md), [ADR 0003](decisions/0003-log-routing.md) |
| DONE | Scheduled Activity source | The additional `Administrative` route from `sub-platform-security` to the Security Analytics-tier `AzureActivity` table is deployed. T-03 matched the live pilot recipient, role and vault scope using the local table. Scheduled rule execution is tracked separately below. [Live T-03 grant](../evidence/T-03-lab-key-vault-role-assignment/README.md#live-pilot-grant-through-the-security-activity-route) |
| DONE | Phase 03 remote state | The Entra-authenticated backend owns the Security Administrative route, the disabled T-05 rule and the Sentinel health diagnostic setting. The post-apply plan returned no changes. [Runtime verification plan](../tests/detections/t-05-sentinel-runtime.md) |
| DONE | Scheduled T-05 zero-match evidence | Two late T-05 Health records show successful scheduled execution with zero query results and zero alerts. The second query-window end falls within the test window. The local control has scheduled Health records. The timing gap remains open. [Late runtime evidence](../tests/detections/t-05-sentinel-runtime.md#late-t-05-scheduled-run-evidence) |
| BLOCKED | Live correlation coverage | T-03 and T-04 verified the grant-to-read keys and T-05 verified ordered synthetic sequences. The full pilot chain awaits an approved private client path. The private endpoint and DNS are configured, and the private client stack has no managed resources. [Live runbook](../tests/detections/t-05-live-runbook.md#current-private-path-check) |
| DONE | Sentinel Health and Audit forwarding | The corrected diagnostic setting delivered rule changes to `SentinelAudit`, and connector events and scheduled T-05 records to `SentinelHealth` in Security. [Late runtime evidence](../tests/detections/t-05-sentinel-runtime.md#late-t-05-scheduled-run-evidence) |
| DONE | Offline T-05 alert, incident and cleanup simulation | One synthetic match produced one simulated alert and one linked incident. Both denied reads were excluded, and repeating cleanup changed nothing. Positive live evidence remains open. [Simulation evidence](../evidence/T-05-identity-to-secret/README.md#offline-alert-incident-and-cleanup-simulation) |
| NEEDS REVIEW | Template fit and costs | Three shortlisted templates were reviewed against the current sources and T-05 match contract. Security log volume is recorded. Actual billing, duplicate Activity volume across workspaces and private test infrastructure costs remain open. [Templates and costs](#templates-and-costs) |

The 2026-12-30 12:54 UTC read-only follow-up confirmed three successful scheduled T-05 runs with zero matches, zero alerts for the rule ID and zero linked incidents. The proxy VM, NAT gateway and public IP were absent during the infrastructure check. The documented query, synthetic checks and scheduled no-match evidence remain available for portfolio use. The full positive live T-05 exercise is still open.

## Remaining work for Phase 03

1. **Clarify scheduled-run timing.** T-05 has scheduled zero-match evidence. Obtain the service-side timing for the late T-05 and local control records. The positive live test still needs its own scheduled execution, alert and incident evidence.
2. **Prepare the private-client test path.** Resolve approval, ownership and cost for hub egress, or identify an eligible private client. Verify Bastion access where used, approved Entra sign-in, private Key Vault DNS and TLS. The exact dummy secret, custodian access and narrow Private Endpoint path require approval for the timed run. [Live runbook](../tests/detections/t-05-live-runbook.md)
3. **Prove the live T-05 chain.** Use the same pilot and tenant for interactive sign-in, the exact dummy-secret `Key Vault Secrets User` grant and an HTTP 200 `SecretGet` within 30 minutes. Include the RBAC 403 control before the grant and after revocation. Verify grant removal and soft-delete the dummy secret through the authorized custodian. Check that the KQL excludes the denied requests from its success chain. [T-05 match contract](../tests/detections/t-05-identity-to-secret.md)
4. **Verify the live alert and incident.** Render and review the scheduled query with the approved live-test secret. During the authorized window, link a successful scheduled run to the emitted alert and link that alert to the incident. Verify the pilot and vault entities and check for duplicate alerts across overlapping lookbacks or late source arrivals. Restore the disabled state and verify cleanup. [Alert and incident checks](../tests/detections/t-05-sentinel-runtime.md#alert-and-incident-verification)
5. **Close the remaining evidence and operating checks.** The T-03 failed-write control at the lab scope is verified in fixtures and remains open for live evidence. Record any decision to accept the synthetic result alone. Record runtime timing, the observed Health/Audit and Activity volumes and costs when available, and the decision to retain or retire the lab rule. Review the final Terraform diff and publish sanitized Phase 03 evidence. [Control matrix](control-mapping.md)

### Live source snapshot

Read-only Azure Monitor and ARM queries on 2026-12-28 starting at 08:55 UTC. Counts use rolling event-time windows. P95 measures `ingestion_time() - TimeGenerated` for valid nonnegative samples in the last 24 hours. Freshness refers to the latest event. These measurements describe the sampled traffic.

| Workspace and source | Seven-day rows | Latest event UTC | 24h rows and valid samples | P95 seconds |
| --- | ---: | --- | ---: | ---: |
| Other · `SigninLogs` | 200 | 08:29:18 | 28 / 28 | 144.7 |
| Other · `AuditLogs` | 875 | 08:27:40 | 34 / 34 | 670.3 |
| Management · `AzureActivity` | 493 | 08:34:26 | 322 / 322 | 691.0 |
| Security · `AZKVAuditLogs` | 90 | 08:49:08 | 90 / 90 | 220.6 |
| Security · `AzureActivity` | 0 | — | 0 / 0 | — |
| Security · `SigninLogs` | 0 | — | 0 / 0 | — |

All six table metadata responses reported the Analytics plan. The four populated sources were within the initial T-01 freshness and P95 targets. A seven-day zero result leaves local event coverage unverified outside that window. P95 does not capture the longest delays. Use source-specific delay observations in scheduling design. The initial 30-minute T-05 event-time correlation window and the scheduled query lookback are separate settings. Test late arrivals and duplicate matches with overlapping query runs. See [T-01 source health](../evidence/T-01-source-health/README.md#initial-freshness-and-delay-criteria) and [Microsoft ingestion delay guidance](https://learn.microsoft.com/en-us/azure/sentinel/ingestion-delay).

### Schema and correlation readiness

| Source | Observed findings | Detection gate |
| --- | --- | --- |
| `SigninLogs` | `TimeGenerated` and `CreatedDateTime` are datetime. `IsInteractive` is bool. `Id`, `UserId`, `UserPrincipalName`, `AADTenantId`, `IPAddress` and `ResultType` are string. All 200 sampled rows were interactive: 138 successes, 62 failures. Event ID, object ID, UPN, directory tenant and IP were populated in all 200. | Use the pilot object ID and `AADTenantId` for T-02. Validate a known positive and failed control for that pilot. Candidate mappings are Account `AadUserId` and `AadTenantId`, and IP `Address`. |
| `AuditLogs` | Observed event ID, operation and result strings plus dynamic `InitiatedBy` and `TargetResources`. | Revisit event-specific target and initiator fields for later directory-change use cases. |
| `AzureActivity` | Observed `EventDataId`, `OperationNameValue`, `ActivityStatusValue`, `Caller`, `_ResourceId` and dynamic `Claims_d`, `Properties_d` and `Authorization_d`. The seven-day role assignment write sample had 15 Success, 18 Start and three Failure rows. The three dynamic containers and resource ID were present on all 36 rows. | Check nested fields on the known lab grant. Treat caller claims as granting actor evidence. Extract and verify the recipient, role definition and effective grant scope independently. |
| `AZKVAuditLogs` | Observed `TimeGenerated`, `_ResourceId`, `OperationName`, `ResultType`, `HttpStatusCode` and dynamic `Identity`. The live sample contained one HTTP 200 and one HTTP 403 `SecretGet`. Both showed `ResultType=Success`. | T-04 uses the HTTP status, `Identity.claim.oid`, and the tenant from `Identity.claim.iss`. It derives a versionless secret scope for comparison with T-03. |

Phase 02 found zero shared `CorrelationId` values between the tested Entra and Activity samples. The observed object-ID overlap concerns Activity callers. T-05 requires the sign-in object ID, **grant recipient**, vault caller, tenant and vault scope, with strict event order within 30 minutes. [T-21](../evidence/T-21-key-vault-audit-logging/README.md), [T-22](../evidence/T-22-kql-validation/README.md#exercise-6--correlation-and-identity-overlap), [Microsoft account and IP identifiers](https://learn.microsoft.com/en-us/azure/sentinel/entities-reference)

### Rule eligibility and operating choices

| Use case | Interactive Logs | Scheduled from Security |
| --- | --- | --- |
| T-02 pilot sign-in | Other is the canonical source and supports interactive development. | T-02 stays a security signal. Other and Security both meet the Sentinel onboarding prerequisite if a later rule needs Entra data. The cross-subscription deployment principal and runtime would require validation. |
| T-03 lab grant | Historical matches from Management and a live pilot match from local Security are verified. | The planned rule can use local Security Activity. Scheduled execution and alert policy still need validation. |
| T-04 dummy secret read | Local Security audit rows are available. | The table and home workspace meet the observed prerequisites. Query, rule execution and alert policy require separate validation if promoted. |
| T-05 three-stage correlation | All source legs ran together. The synthetic full sequence passed. A live pair matched and no full live sequence was observed. | Use the verified local Security Activity source for the RBAC leg. The cross-subscription Other dependency still needs runtime evidence. |

Keep the existing routes under [ADR 0003](decisions/0003-log-routing.md). Evaluate its preferred direct Activity route only with Project 01 agreement on subscription and category scope, intentional duplicate volume, billing and diagnostic-setting ownership. Confirm that the category scope covers the lab grant and assess the full category volume. Onboarding Management instead would require a workspace-wide cost review and make access to two remote subscriptions part of the rule's operational dependencies. Retain the canonical Other Entra copy for the pilot and preserve the Management sign-in route used by Project 02.

Microsoft requires Sentinel onboarding on all referenced workspaces. In a cross-subscription rule, loss of a source grant by the rule creator can stop execution. Prove a later rule run from rule health evidence for its rule ID and UTC run window. Record alert and incident creation separately when configured. [Cross-workspace requirements](https://learn.microsoft.com/en-us/azure/sentinel/extend-sentinel-across-workspaces-tenants), [cross-subscription failures](https://learn.microsoft.com/en-us/azure/sentinel/troubleshoot-analytics-rules), [runtime health](https://learn.microsoft.com/en-us/azure/sentinel/monitor-analytics-rule-integrity)

### Templates and costs

On **2026-12-29 at 15:05 UTC**, ARM returned these three scheduled templates. The T-05 match contract remains the custom ordered sign-in, exact-scope grant and successful secret read. [ARM template inventory](https://learn.microsoft.com/en-us/rest/api/securityinsights/alert-rule-templates/list?view=rest-securityinsights-2025-09-01)

| Template | Observed dependency and fit |
| --- | --- |
| Mass secret retrieval from Azure Key Vault | References `AzureDiagnostics` and declares the Azure Key Vault connector. Its use case is retrieval volume. T-05 uses `AZKVAuditLogs` and a single successful read tied to a grant. |
| Sensitive Azure Key Vault operations | References `AzureDiagnostics` and declares the Azure Key Vault connector. Its use case is sensitive operations. The lab test additionally requires actor and scope correlation across three events. |
| Privileged Accounts - Sign in Failure Spikes | References `IdentityInfo` and declares Microsoft Entra ID and Behavior Analytics connectors. It covers failed sign-in spikes. T-05 starts with a successful interactive sign-in by the designated pilot. |

Security's `Usage` table reported **0.181672 MB** of `AZKVAuditLogs` marked billable and **0.062104 MB** of `AzureActivity` with zero marked billable over the seven complete UTC days from **December 22 through December 28**. There were no usage rows for `SentinelHealth` or `SentinelAudit` in that window. These are reported ingestion units. Actual billing and duplicate Activity volume across workspaces require separate evidence.

The live budget readback confirmed EUR 5 monthly and EUR 0 evaluated spend for Security. Phase 02 recorded EUR 0.240965 month-to-date in reported Sentinel cost at Other. The Security budget sends notifications and covers the Security subscription. Validate current usage and billing before approving any new ingestion or workspace onboarding. [T-23](../evidence/T-23-phase-02-cost-review/README.md), [Sentinel billing](https://learn.microsoft.com/en-us/azure/sentinel/billing)

### Terraform provider verification

`terraform providers schema -json` ran with Terraform 1.14.5 and the installed AzureRM 5.0.0 plugin in an isolated local initialization. The required scheduled-rule attributes are `name`, `display_name`, `log_analytics_workspace_id`, `query` and `severity`. The schema exposes `query_frequency`, `query_period`, `trigger_operator`, `trigger_threshold`, `tactics`, `techniques`, `enabled`, `custom_details`, `suppression_enabled` and `suppression_duration`. It includes `entity_mapping.field_mapping`, `alert_details_override`, `event_grouping` and `incident.grouping`. Each entity mapping needs one to three field mappings. The incident block, when used, requires `create_incident_enabled` and a grouping block.

The provider schema verifies names, shapes and required attributes. Verify durations, enumerations, mapping constraints, defaults and live Azure behavior when authoring the rule. Set the intended enabled state explicitly. [HashiCorp scheduled-rule documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/sentinel_alert_rule_scheduled), [Microsoft scheduling and grouping](https://learn.microsoft.com/en-us/azure/sentinel/scheduled-rules-overview)

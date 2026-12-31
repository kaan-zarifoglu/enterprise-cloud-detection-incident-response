# Evidence index

Each test record summarizes the observations, scope and limitations. The linked screenshots below accompany the written findings. Other capture names in the test records refer to private material.

## Phase 01

T-00 remains the bootstrap record. T-01 through T-06 are reserved for the existing detection and response tests. Phase 01 closeout verified the required T-07 through T-15 records. See the [acceptance report](../docs/phase-01.md#completion-report).

| Test | Evidence |
| --- | --- |
| T-07 | [Workspace and log routes](T-07-existing-workspace/README.md) |
| T-08 | [Sentinel onboarding and Defender portal readback](T-08-sentinel-onboarding/README.md) |
| T-09 | [SOC RBAC inventory, Reader pilot and verified Responder rollout](T-09-soc-rbac/README.md) |
| T-10 | [SOC Reader evidence](T-10-least-privilege/README.md) and [verified Responder tests and cleanup](T-10-least-privilege/responder-test.md) |
| T-11 | [Workspace and table retention before and after onboarding](T-11-retention/README.md) |
| T-12 | [Budget, cost review](T-12-cost-governance/README.md) |
| T-13 | [Workspace assessment and verified saved plan](T-13-terraform-plan/README.md) |
| T-14 | [Approved apply summary and remote state](T-14-terraform-apply/README.md) |
| T-15 | [Post-apply plans and final closeout](T-15-terraform-idempotency/README.md#phase-01-closeout) |

## Phase 02

See the [Phase 02 completion report](../docs/phase-02.md#completion-report) for the acceptance results and Phase 03 handover.

- [T-01 Source health](T-01-source-health/README.md)
- [T-16 Log source inventory](T-16-log-source-inventory/README.md)
- [T-17 Cross-workspace Activity Log query](T-17-cross-workspace-query/README.md)
- [T-18 Lab Key Vault deployment](T-18-lab-vault-deployment/README.md)
- [T-19 Microsoft Entra log ingestion and route reuse](T-19-entra-log-ingestion/README.md)
- [T-20 Azure Activity Log coverage and access](T-20-azure-activity-access/README.md)
- [T-21 Key Vault audit route assessment](T-21-key-vault-audit-logging/README.md)
- [T-22 KQL validation for Entra and Azure Activity](T-22-kql-validation/README.md)
- [T-23 Phase 02 cost review](T-23-phase-02-cost-review/README.md)

## Phase 03

- [Portfolio closeout](../docs/phase-03.md#portfolio-closeout)
- [Readiness assessment and anonymized live inventory](../docs/phase-03.md)
- [T-02 successful interactive pilot sign-in](T-02-successful-interactive-pilot-sign-in/README.md) (query, synthetic controls and live operator validation complete)
- [T-03 lab Key Vault role assignment](T-03-lab-key-vault-role-assignment/README.md) (query, synthetic controls and historical grants verified. Live pilot-recipient grant verified. Lab-scoped failed write remains open.)
- [T-04 lab Key Vault SecretGet](T-04-lab-key-vault-secret-get/README.md) (query, synthetic controls, both live HTTP outcomes and caller checks verified)
- [T-05 identity-to-secret correlation](T-05-identity-to-secret/README.md) (synthetic sequences verified. Live grant-to-read pair observed. Scheduled no-match runs verified.)
- [T-05 offline alert, incident and cleanup simulation](T-05-identity-to-secret/README.md#offline-alert-incident-and-cleanup-simulation) (one simulated alert and linked incident. Positive live verification remains open.)

## Phase 04

- [Read-only readiness snapshot](../docs/phase-04.md#read-only-azure-snapshot) links the current retention, coverage and cross-workspace checks.
- [H-01 sanitized execution evidence](../reports/threat-hunting/h-01-historical-key-vault-access.md#execution-evidence) records the historical window and aggregates and links the existing T-03, T-04 and T-21 evidence.

- [H-02 sanitized run evidence](../reports/threat-hunting/h-02-unusual-sign-in-patterns.md#execution) records the two UTC windows, event quality checks, aggregate timing and IP novelty results.

- [H-03 sanitized run evidence](../reports/threat-hunting/h-03-unexpected-privilege-assignments.md#execution-and-tests) records the source counts, fixture checks, grant and deletion timeline, and ARM readbacks.
- [H-04 sanitized run evidence](../reports/threat-hunting/h-04-suspicious-group-membership-changes.md#execution-and-tests) records the Entra membership audit window, fixture checks, role and membership readbacks, and separate PIM and ownership observations.
- [H-05 sanitized run evidence](../reports/threat-hunting/h-05-unusual-service-principal-activity.md#execution-and-tests) records the historical window, fixture checks, native Graph parity and workload sign-in findings.
- [H-06 sanitized run evidence](../reports/threat-hunting/h-06-abnormal-secret-access-patterns.md#execution-and-tests) records the historical window, fixture checks, normalized scope, HTTP outcomes and RBAC lifecycle evidence.
- [H-07 sanitized run evidence](../reports/threat-hunting/h-07-monitoring-configuration-changes.md#execution-and-tests) records the historical diagnostic changes, native Activity cross-check, ARM readback and stream delivery observations.
- [H-08 sanitized run evidence](../reports/threat-hunting/h-08-historical-identity-to-secret.md#execution-and-tests) records the historical window, fixture checks, grant/read/removal sequence and token equality results without publishing token identifiers.

Use Hunt IDs for investigation evidence.

## Phase 05

- [Offline controlled simulation](../docs/phase-05.md#offline-acceptance) records the local rerun and links the existing T-05 fixture and live acceptance requirements.

## Phase 06

- [T-06 tabletop report](../reports/t-06-incident-response-tabletop.md) records the historical evidence, response decisions and remaining live verification. See the [live closure gates](../reports/t-06-incident-response-tabletop.md#containment-and-recovery-verification-for-live-t-06).

## Phase 07

- [Stack 04 deployment verification](../terraform/stacks/04-soar-automation/deployment-plan.md#apply-and-post-apply-verification) records ten managed resources, the disabled automation and a Terraform refresh plan with no changes.
- [Stack 04 teardown verification](../terraform/stacks/04-soar-automation/deployment-plan.md#teardown-and-post-apply-verification) records ten removals, an empty stack inventory and the post-apply checks for the shared workspace and T-05 analytics rule.
- [SOAR offline evidence](../docs/phase-07.md#offline-evidence) records the notification simulation, template checks and 18 adapter and host tests. Live SOC receipt and operational failure monitoring remain open.

## Phase 08

- [Monitoring and ingestion report](../docs/phase-08.md) records the fixed UTC window, aggregate readback, route coverage and measurement limits.

## Phase 09

- [Validation closeout](../docs/phase-09.md) records the repeated offline negative controls, historical cleanup evidence and open live acceptance.

## Reviewed screenshots

- [T-01 · The planned SOC Reader grant limits Entra access to SigninLogs and AuditLogs](T-01-source-health/screenshots/13-entra-soc-reader-terraform-plan.png)
- [T-10 · The seven-day StorageBlobLogs query returned 126 events](T-10-least-privilege/screenshots/02-security-workspace-log-query.png)
- [T-19 · The cross-workspace query returned 924 audit events and 192 sign-ins](T-19-entra-log-ingestion/screenshots/03-security-cross-workspace-entra-counts.png)
- [T-20 · The Management workspace returned 290 Administrative events across four subscriptions](T-20-azure-activity-access/screenshots/01-activity-cross-workspace-coverage.png)
- [T-21 · Two distinct identities attempted SecretGet. One succeeded and the other received HTTP 403](T-21-key-vault-audit-logging/screenshots/06-key-vault-secret-access-results.png)
- [T-21 · Terraform removed five temporary probe resources. The follow-up plan showed no changes](T-21-key-vault-audit-logging/screenshots/10-key-vault-probe-cleanup.png)
- [T-21 · Readback confirmed soft deletion of the dummy secret and removal of the temporary access and compute resources](T-21-key-vault-audit-logging/screenshots/11-key-vault-probe-secret-soft-delete.png)
- [T-22 · All four Azure Activity categories had valid latency measurements](T-22-kql-validation/screenshots/08-activity-ingestion-latency.png)
- [T-22 · Two object IDs overlapped with Azure Activity in each Entra table. Overlap alone cannot establish causation](T-22-kql-validation/screenshots/12-entra-activity-objectid-overlap.png)

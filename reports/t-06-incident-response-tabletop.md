# Phase 06 | T-06 incident response tabletop

**Status:** Tabletop completed on 2026-12-30. Live T-06 containment effectiveness and operational closure remain open.

## Executive summary and business impact

The exercise reviewed a successful read of an inert Key Vault secret following a temporary grant. The historical evidence identifies an approved managed-identity probe and confirms later removal of the exact secret-scope assignment. A separate caller was authenticated and denied. The case is **Expected Lab Activity** with high confidence for the observed read and denial. Effective access for the original reader after revocation remains unverified. A production analogue could expose a credential to the reader and affect dependent workloads. The exercise evidence covers the lab secret.

## Scope, severity and confidence

The tabletop assumes the SOC starts with a reported grant-to-read finding. **Medium** is the initial tabletop triage severity, based on the single secret, bounded scope and incomplete authorization context at intake. The historical evidence is the [H-08 correlation](threat-hunting/h-08-historical-identity-to-secret.md), [T-04 read and denial evidence](../evidence/T-04-lab-key-vault-secret-get/README.md) and [T-21 cleanup evidence](../evidence/T-21-key-vault-audit-logging/README.md#approved-cleanup). The [Phase 05 simulation](../docs/phase-05.md#offline-acceptance) provides a modeled Sentinel alert, incident and post-revocation result for a separate interactive pilot scenario. Each evidence set retains its own identity and time context. Sentinel incident investigation uses a work queue, evidence and entities to support the SOC's decisions. [Incident investigation in Microsoft Defender](https://learn.microsoft.com/en-us/defender-xdr/investigate-incident-cases)

## Historical timeline

| UTC on 2026-12-28 | Event | Actor and scope | Evidence |
| --- | --- | --- | --- |
| 07:30:44.774 | Successful Key Vault Secrets User assignment | Separate grantor assigned the reader managed identity at the exact dummy-secret scope | H-08 |
| 07:32:22.046 | Successful Key Vault authentication | Same reader and directory tenant, with the verified Key Vault audience | H-08 |
| 07:32:22.196 | SecretGet returned HTTP 200 and RBAC authorized | Reader managed identity, same secret, matching token identifier | H-08 and T-04 |
| 07:32:22.615–07:32:22.774 | Successful authentication followed by HTTP 403 with RBAC authorization false | Separate managed identity, same secret, matching token identifier for its own request | H-08 and T-04 |
| 07:44:04.330 | Successful role-assignment deletion | Exact assignment from 07:30:44 removed | H-08 |
| 08:13:27 | Successful soft delete | Separate authorized cleanup caller on the same dummy secret; recovery metadata retained | T-21 |

## Tabletop decisions

| Evidence presented | Decision reached | Result |
| --- | --- | --- |
| Initially, both SecretGet rows show `ResultType=Success`. | Check HTTP status, RBAC authorization, caller and scope before counting exposure. Determine which source events refer to the same token. | One content read. The separate caller's denied attempt is retained as context. |
| The temporary grant and successful delete are verified. No historical post-revocation request by the original reader is available. | Record control-plane removal as verified. Keep effective data-plane containment open. The earlier 403 belongs to a different caller. | The table does not accept a wrong-caller denial as closure evidence. |
| The custodian's later soft delete and recovery record are verified. | Record recovery and cleanup. An HTTP 404 after soft deletion would verify resource absence at the active scope. The denial control needs the dummy secret to be active. | Cleanup evidence is available and the effective-access check remains open. |
| Phase 05 models a post-revocation 403 and a linked alert and incident. | Accept the scenario as an offline workflow control. Preserve the historical classification and keep live Sentinel and response evidence open. | Tabletop complete. No Azure Sentinel incident was created or closed for this exercise. |

## Containment and recovery verification for live T-06

| Gate | Required live evidence | Tabletop status |
| --- | --- | --- |
| Scope and attribution | Preserved UTC timeline, same tenant and caller, exact versionless secret scope, distinct grantor, and a linked grant/read pair | Historical evidence verified for the workload example |
| Remove temporary access | Successful delete and exact-assignment absence in ARM, with any permitted propagation interval recorded | Historical assignment removal verified; fresh live exercise pending |
| Verify effective denial | Original reader, same tenant and active dummy secret, approved private DNS and TLS, HTTP 403 with `ForbiddenByRbac` after removal | Open |
| Resolve unexpected continued access | If the same caller still gets HTTP 200 after the bounded propagation window, keep the case open and review exact, inherited and group-based assignments with the vault owner. If the check times out or returns an ambiguous error, record it as unverified. | Decision exercised; no live attempt |
| Verify recovery and cleanup | Approved custodian soft deletes the exact dummy secret after denial verification or on timeout per the runbook. Verify active-object absence, recovery metadata, removal of temporary grants and test infrastructure, and disabled rule state. | Historical secret cleanup observed; future-run cleanup pending |
| Case closure | Record the lab classification, linked live alert and incident where applicable, the verified denial and cleanup. Preserve the approval and scope record. | Tabletop report complete; live acceptance open |

RBAC removal can take time to become effective. Keep the approved retry period bounded, and preserve each outcome in the evidence timeline. [Azure RBAC propagation guidance](https://learn.microsoft.com/en-us/azure/role-based-access-control/troubleshooting) · [Key Vault soft-delete overview](https://learn.microsoft.com/en-us/azure/key-vault/general/soft-delete-overview)

## Corrective actions, proposed owners and checkpoints

| Action | Proposed owner | Checkpoint |
| --- | --- | --- |
| Confirm the private client, approved Entra path and separate pilot, grantor and custodian responsibilities. | Network owner and lab operator | Before authorizing the live exercise |
| Capture exact assignment removal and same-caller RBAC denial while the secret is active. | Granting administrator and run observer | During the approved test, before soft deletion |
| Link live Sentinel evidence and record any open response controls in the incident record. | SOC analyst and incident owner | Before operational closure |

The tabletop exercised triage, attribution, containment decisions and closure criteria with existing evidence. Azure resources, rules, incidents, grants and secrets were unchanged during the exercise.

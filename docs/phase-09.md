# Phase 09 | Validation

**Status:** Offline negative controls repeated and existing cleanup evidence reviewed on **2026-12-30**. The live acceptance items below remain open. No Azure operations were performed during this phase.

## Offline rerun

Use PowerShell from the repository root:

```powershell
pwsh -NoProfile -File tests/detections/Test-T05OfflineContract.ps1
pwsh -NoProfile -File tests/detections/Simulate-T05Response.ps1
pwsh -NoProfile -File tests/automation/Simulate-SoarNotification.ps1
pwsh -NoProfile -File scripts/Test-Foundation.ps1
```

| Check | Observed result |
| --- | --- |
| [T-05 renderer and offline reference model](../tests/detections/Test-T05OfflineContract.ps1) | Rendered the versioned T-05 query locally with synthetic identifiers. All 20 modeled negatives returned zero matches. The three positive controls each matched once, at 1,200, 1,800 and 1,140 seconds. |
| [T-05 response simulation](../tests/detections/Simulate-T05Response.ps1) | Simulated HTTP 403 → 200 → 403. The adjacent evaluation slices returned 0, 1 and 0 matches. One simulated alert linked to one simulated incident. |
| Modeled T-05 cleanup | The rule finished disabled, the temporary client and proxy were gone from the model, and the recovery record was retained. The unrelated grant and shared assets were preserved. Repeating cleanup made zero changes. |
| [Phase 07 notification simulation](../tests/automation/Simulate-SoarNotification.ps1) | A replay after acceptance or failure was suppressed. HTTP 403 and an uncertain timeout reached manual review after one attempt. Repeated 429 responses reached manual review after three attempts. An update event and a missing incident ID sent nothing. |

The T-05 contract model follows the scenarios in the existing fixture. It covers tenant, principal, vault and secret scope, role, time order and the 30-minute boundary, failed operations and missing fields. It independently models the documented rules and renders the current KQL. Azure Monitor execution of the T-02 through T-05 and hunting fixtures remains evidenced by their previous recorded runs. The Phase 09 rerun used PowerShell only. [T-05 synthetic KQL evidence](../evidence/T-05-identity-to-secret/README.md#synthetic-controls)

## Existing cleanup evidence

| Scope | Verified in the existing record | Limits |
| --- | --- | --- |
| T-21 Key Vault lab probe | The approved rollback removed the test compute and probe role. The later private-path cleanup soft-deleted the dummy secret, retained its recovery record and confirmed the active resource and temporary custodian grant, definition and client assets absent. The shared Private Endpoint, DNS link and audit route remained. | The probe was a separate workload exercise. The evidence cannot verify the future T-05 pilot's cleanup. [T-21 cleanup readback](../evidence/T-21-key-vault-audit-logging/README.md#private-soft-delete-completed) |
| H-08 historical identity-to-secret | The historical successful workload read was followed by deletion of the exact role assignment. The HTTP 403 observation belonged to the separate denied identity. | Effective access for the original reader after revocation remains unverified. [H-08 findings](../reports/threat-hunting/h-08-historical-identity-to-secret.md#findings-and-follow-up) |
| T-05 partial Corp client rollback | The existing December 28 record confirms removal of the earlier NIC, NAT gateway and test subnet, an empty client state at that time, and absence of the temporary Project 01 rule. | This verifies the partial deployment rollback. The full positive pilot run and its cleanup are pending. [Corp rollback](../terraform/stacks/03-t05-private-client/README.md#partial-apply-on-2026-12-28) |
| T-05 Connectivity proxy | The December 30 readback found the proxy VM, NAT gateway and public IP absent. The proxy DNS zone and Corp link remained in that readback. | Terraform state reconciliation is open. The proxy readback returned HTTP 403 for state, and the Phase 05 read-only preflight did not verify both backends. [Phase 05 preflight](phase-05.md#live-acceptance-remains-open) |
| T-05 rule and live pilot cleanup | The recorded readback found the rule disabled and three successful scheduled no-match executions. The complete interactive pilot lifecycle was validated in the offline model. | Restore and verify the disabled rule state after any future live test. The next live run needs exact run-specific grant, secret and infrastructure cleanup evidence. [Phase 03 closeout](phase-03.md#portfolio-closeout) · [Phase 05 offline acceptance](phase-05.md#offline-acceptance) |

## Open live acceptance

| Item | Evidence required |
| --- | --- |
| Approved T-05 test path and baseline | Confirm the private client, approved Entra egress, private DNS and vault TLS. Reconcile Terraform backend access and current asset state for any stack selected for reuse. Determine the disposition of the residual proxy DNS zone and link. |
| T-03 failed write at lab scope | Verify a permitted live failed-write control at the lab scope, or document an explicit decision to accept the fixture coverage. Prior failures elsewhere and the modeled exclusion are separate evidence. |
| T-05 positive live run | Same interactive pilot and tenant, exact secret-scope grant, HTTP 200 within the 30-minute contract, and a matching scheduled run, alert and incident. Confirm the pre-grant denied control and preserve the original source references privately. |
| T-06 containment and T-05 cleanup | Same caller and active dummy secret after revocation, with HTTP 403 and `ForbiddenByRbac`. Verify exact grant absence, secret soft delete and recovery record, authorized removal of temporary assets and rule disabled. The tabletop and offline model support the decision flow. [T-06 closure gates](../reports/t-06-incident-response-tabletop.md#containment-and-recovery-verification-for-live-t-06) |
| Sentinel scheduler timing | The H-07 investigation verified forwarding after correction. The delayed scheduled Health entries still require service-side timing evidence. |
| Phase 07 live SOAR | Verify the approved trigger, real receipt, replay suppression across separate executions and observable failure state. [SOAR live acceptance](phase-07.md#live-acceptance) |

The [Terraform stack guide](../terraform/README.md#stack-numbering-and-deployment) maps the SOAR stack to Phase 07. Phase 08 reporting is delivered as [Markdown and KQL](phase-08.md). Phase 09 adds no deployment work or new screenshots.

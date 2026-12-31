# Phase 05 | Controlled attack simulation

**Status:** Offline validated. Positive live acceptance is open.

The exercise models a temporary secret-read grant to the approved T-02 pilot, one successful read of an inert lab secret, and verified revocation. The exercise reuses the [T-05 detection contract](../tests/detections/t-05-identity-to-secret.md) and [live runbook](../tests/detections/t-05-live-runbook.md). The historical H-08 managed-identity chain supplies investigation context for the [T-06 tabletop](../reports/t-06-incident-response-tabletop.md).

## Offline acceptance

The existing [in-memory simulation](../tests/detections/Simulate-T05Response.ps1) passed again on **2026-12-30 at 18:22:53 UTC**. The simulation consumes a normalized positive fixture result. KQL execution and deployed rule behavior have their own results in the [T-05 evidence record](../evidence/T-05-identity-to-secret/README.md).

| Check | Observed offline result |
| --- | --- |
| Access controls | HTTP 403 before the grant, HTTP 200 after the grant, HTTP 403 after revocation while the dummy secret remained active |
| Adjacent scheduler slices | 0, 1 and 0 matches across three simulated five-minute evaluation clocks |
| Alert and incident | One simulated alert linked to one simulated incident |
| Cleanup | Pilot grant revoked after the read, dummy secret recovery record retained, zero remaining modeled test assets and rule returned to disabled. A repeat cleanup made zero changes. |

## Live acceptance remains open

The [December 30 readback](../docs/phase-03.md#portfolio-closeout) confirmed the deployed rule was disabled and recorded three successful scheduled no-match runs. The Phase 05 read-only preflight confirmed an approved vault endpoint and an enabled pilot. It did not identify a usable Corp client with approved Entra egress. The last metadata attempt could not verify the two Terraform backends. Select the approved client path and confirm access, cost, test duration and cleanup ownership before a live run.

Live acceptance requires the approved private path, the same interactive pilot and tenant across sign-in, exact-scope grant and HTTP 200 within 30 minutes, and denied controls before grant and after revocation. Capture the matching scheduled run, exact alert and linked incident, then verify removal of temporary access and assets, dummy-secret soft deletion and disabled rule state. The [live evidence checklist](../tests/detections/t-05-live-runbook.md#scheduled-alert-and-incident-evidence) records these as separate checks.

Phase 05 offline acceptance and T-06 tabletop completion use local evidence. Azure configuration was unchanged.

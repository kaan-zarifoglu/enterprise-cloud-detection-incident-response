# Detection coverage

T-01 is complete. [T-02](../evidence/T-02-successful-interactive-pilot-sign-in/README.md) and [T-04](../evidence/T-04-lab-key-vault-secret-get/README.md) passed synthetic and live validation as standalone signals. [T-03](../evidence/T-03-lab-key-vault-role-assignment/README.md) passed synthetic validation and matched historical lab grants and a temporary pilot grant in Security. Its live lab-scoped failed-write control remains open. [T-05](../evidence/T-05-identity-to-secret/README.md) passed the synthetic sequence tests and found a grant-to-read pair in live telemetry. Three scheduled no-match runs are recorded and the rule is disabled. The live three-stage positive, scheduled alert and linked incident remain open. T-06 tabletop is complete. Same-caller post-revocation denial remains open for live acceptance. [Readiness and rule inventory](phase-04.md#04a--readiness-assessment) Use UTC timestamps and a single tenant for the pilot.

| ID | Signal | Positive test | Negative control |
| --- | --- | --- | --- |
| [T-01](../evidence/T-01-source-health/README.md) | Source health | Fresh sample from each source | Missing source is flagged as unknown coverage |
| [T-02](../tests/detections/t-02-successful-interactive-pilot-sign-in.md) | Entra sign-in signal | Successful interactive pilot sign-in | Verified failed sign-in for the pilot excluded from success set |
| [T-03](../tests/detections/t-03-lab-key-vault-role-assignment.md) | Azure RBAC | Successful grant to pilot at lab vault | Failed lab write excluded |
| [T-04](../tests/detections/t-04-lab-key-vault-secret-get.md) | Vault audit | HTTP 200 dummy secret read with verified caller and scope | Observed HTTP 403 RBAC-denied read excluded |
| [T-05](../tests/detections/t-05-identity-to-secret.md) | Correlation | T-02 through T-04 for one principal and tenant, in strict order within 30 minutes | Identity, scope, role or time mismatch. Missing fields or steps. Failed operations. |
| [T-06](../reports/t-06-incident-response-tabletop.md) | Response tabletop completed. Live effectiveness open. | Verify exact grant removal and same-caller RBAC denial while the dummy secret remains active. | Continued HTTP 200 after the allowed propagation window keeps the case open. |

The initial 30-minute window is a test parameter. Compare sign-in object ID with the grant recipient and vault caller. Preserve the granting actor separately. Require matching vault scope. If recipient or scope cannot be resolved, classify the chain as incomplete. Record alternative explanations such as approved maintenance.

## Phase 04 hunting coverage

| Hunt | Validation state | Relationship to detections |
| --- | --- | --- |
| [H-01](../reports/threat-hunting/h-01-historical-key-vault-access.md) | Historical hunt reviewed. Known lab access and removal activity explained. | T-03 and T-04 support exact grant-to-read attribution. The managed-identity access lacks the interactive T-02 leg for full T-05. |
| [H-02](../reports/threat-hunting/h-02-unusual-sign-in-patterns.md) | Executed. Insufficient Telemetry for a representative pilot baseline. | T-02 supplies the pilot and validation context. H-02 compares counts, outcomes, UTC hours and IPs across two windows. |
| [H-03](../reports/threat-hunting/h-03-unexpected-privilege-assignments.md) | Executed. Prioritized grants explained by documented provisioning and testing. | Extends T-03's actor/recipient validation to broader scopes and correlates exact-ID removals. |
| [H-04](../reports/threat-hunting/h-04-suspicious-group-membership-changes.md) | Executed. The elevated SOC membership was removed as planned. One application-initiated group change remains inconclusive. | Adds Entra group and service-principal actor context to H-03's Azure RBAC coverage. PIM eligibility reads remain restricted. |
| [H-05](../reports/threat-hunting/h-05-unusual-service-principal-activity.md) | Executed as a bounded review. Insufficient Telemetry for workload anomaly detection. | Separates application sign-ins from H-02's interactive sign-ins and managed identities. Uses credential and target-resource evidence to review the one failed assertion. |
| [H-06](../reports/threat-hunting/h-06-abnormal-secret-access-patterns.md) | Executed. Expected Lab Activity for the observed reads. Insufficient Telemetry for a representative access baseline. | Uses the T-04 HTTP outcome contract and H-03 lifecycle context to confirm a matching grant. Separates read attempts from resource metadata, version listing and cleanup. |
| [H-07](../reports/threat-hunting/h-07-monitoring-configuration-changes.md) | Executed. Two successful rule writes lacked Audit records under the original Sentinel scope. All four sampled rule changes matched after correction. | Validates route coverage for T-01 and keeps Sentinel forwarding, scheduler timing and T-05 positive acceptance separate. |
| [H-08](../reports/threat-hunting/h-08-historical-identity-to-secret.md) | Executed. One historical managed-identity chain with matching token records and verified later removal. | T-02 through T-05 remain the interactive contract. The separate historical workload path distinguishes successful authentication from HTTP 403 authorization. |

See the [hunt catalog](../hunting/README.md) and [detection improvement backlog](../reports/threat-hunting/README.md#detection-improvement-backlog).

## Phase 01 foundation controls

| ID | Control | Status |
| --- | --- | --- |
| T-07 | Existing workspace, source routing and baseline | Verified |
| T-08 | Sentinel onboarding and Defender workspace connection | Azure onboarding and Defender portal connection verified |
| T-09 | SOC group and scoped role inventory | Reader pilot membership, empty Responder group after cleanup and both sets of scoped grants verified |
| T-10 | Least-privilege positive and negative tests | Reader and Responder access checks complete, synthetic incident closed and temporary grant removed |
| T-11 | Workspace and table retention | Verified before and after onboarding |
| T-12 | Budget and cost governance | Budget, configured alerts and reported cost verified, delivery unobserved |
| T-13 | Reviewed deployment plan | Saved plan reviewed and verified |
| T-14 | Approved deployment | Passed |
| T-15 | Post-deployment idempotency | Passed, final read-only closeout plan exit code 0 |

See the [evidence index](../evidence/README.md#phase-01).

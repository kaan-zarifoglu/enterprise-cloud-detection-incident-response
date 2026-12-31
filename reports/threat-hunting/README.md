# Phase 04 | Threat hunting summary

The Phase 04 historical hunt scope is complete. This report indexes the eight investigations, telemetry limitations and evidence-backed detection improvements. See the [readiness assessment](../../docs/phase-04.md) and [hunt catalog](../../hunting/README.md).

| Hunt | Status | Outcome |
| --- | --- | --- |
| [H-01](h-01-historical-key-vault-access.md) | Reviewed | Expected Lab Activity. A known managed-identity probe made the successful read. A separate denied test identity returned HTTP 403. The reviewed assignments had later successful deletes. |
| [H-02](h-02-unusual-sign-in-patterns.md) | Executed | Insufficient Telemetry. The pilot had 17 events on one baseline day and 53 events on four review days. Six review IPs were absent from the baseline. |
| [H-03](h-03-unexpected-privilege-assignments.md) | Executed | 18 successful grants, five later removed. Prioritized access-delegation grants and state-container self-assignments align with documented activity. |
| [H-04](h-04-suspicious-group-membership-changes.md) | Executed | 13 adds and two removals. Responder and emergency-group changes matched lab evidence. One application-initiated group change remains inconclusive. |
| [H-05](h-05-unusual-service-principal-activity.md) | Executed | Insufficient Telemetry for anomaly detection. Three principals had 22 sign-ins. Two lab apps were attributed and the single failed assertion was reviewed. |
| [H-06](h-06-abnormal-secret-access-patterns.md) | Executed | One authorized lab read and one denied test against the same secret. The exact grant preceded the read by 97.422 seconds. The baseline was too sparse for frequency or breadth inference. |
| [H-07](h-07-monitoring-configuration-changes.md) | Executed | Confirmed missing Sentinel Audit records under EyesOn. Corrected SentinelHealth scope delivered all four sampled rule changes. Other route startup and individual probe limits are documented. |
| [H-08](h-08-historical-identity-to-secret.md) | Executed | One token-correlated managed-identity grant, read and removal lifecycle. A different authenticated caller was denied. Zero complete interactive pilot chains. |

## Detection improvement backlog

| Priority | Evidence | Candidate and rationale |
| --- | --- | --- |
| P1 | H-01 and [T-04](../../evidence/T-04-lab-key-vault-secret-get/README.md) | Preserve HTTP result, authorization state, caller and versionless scope in vault investigations. HTTP 200 and 403 both appeared with `ResultType=Success`. Keep T-04's success contract and assess whether a separate denied-access signal has enough events for useful triage. |
| P1 | H-01, H-08 and [T-05](../../evidence/T-05-identity-to-secret/README.md) | Keep the exact-scope interactive contract and its separate live acceptance gate. Evaluate a workload-specific correlation using verified audience, recipient, actual caller, token equality where available, HTTP outcome and the exact assignment removal. Confirm workload table access and runtime coverage before deploying a rule. Nearby grants, Reader roles and different callers can produce false associations. |
| P2 | H-01 and [T-03](../../evidence/T-03-lab-key-vault-role-assignment/README.md) | Consider adding assignment lifecycle context to investigation output. Deduplicate identical native Activity events across feeds, preserve distinct successful delete events, and associate removals by assignment ID. Scope and approved-change context are prerequisites for any privilege-change alert. |
| P2 | H-02 | Establish sufficient per-identity history before considering an off-hour or new-IP rule. The pilot had one active baseline day. Lab exercises, network changes and shared egress can produce false positives. Check activity over several days and weeks, and record known lab and egress context before evaluating alert thresholds. |
| P2 | H-03 | Triage access-delegation and data-write self-grants using stable role IDs, exact scopes and approved-change context. Preserve unresolved requests for review. The two Sentinel onboarding grants would otherwise be false positives. |
| P2 | H-04 | Track group membership and ownership changes using reviewed group IDs for Entra roles, Azure RBAC and policy exclusions. Triage application-initiated ownership changes and account for expected onboarding and responder cleanup. Obtain PIM eligibility coverage through an approved read context. |
| P2 | H-05 | Establish per-principal history and verify SOC Reader workload-source access before enabling novel-destination or frequency alerts. Preserve credential type, authentication outcomes, destination app/tenant and lab context for future failure triage. |
| P2 | H-06 | Establish reviewable vault coverage before applying volume or distinct-secret thresholds. Separate content reads from version metadata and cleanup. Attach exact-scope grant context to successful reads and preserve authorization flags on denials. |
| P1 | H-07 | Validate diagnostic source scope, workspace destination and categories after changes. Compare known eligible events against destination logs and record service-specific startup and ingestion delays. A healthy connector event can coexist with delayed scheduled-rule reporting. |

Operational follow-up remains for the inconclusive H-04 group change, representative baseline coverage, the H-07 scheduler timing investigation and the full positive T-05 scheduled alert and incident. Native Sentinel write permissions were outside the read-only hunt scope. The [T-06 tabletop](../t-06-incident-response-tabletop.md) uses H-08 as its historical evidence.

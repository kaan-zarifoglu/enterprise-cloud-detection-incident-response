# Phase 00 design and readiness

A security analyst must distinguish approved vault maintenance from unexpected privileged access. The pilot covers one tenant, a lab principal, a scoped grant and synthetic vault data. Production response, collection of secret values, endpoint forensics and tenant-wide policy changes are outside scope.

## Log source and risk register

| Planned source | Question and join | Risk and acceptance test |
| --- | --- | --- |
| Entra sign-in logs | Which tenant and object signed in successfully? | Display names collide. Match tenant and object ID and test a different user. |
| Entra audit logs | Did group or directory changes explain access? | Missing audit history can obscure inherited access. Confirm freshness and record unresolved membership. |
| Azure Activity Log | Who granted which role to whom at which scope? | The initiator may differ from the recipient. Resolve assignment metadata before correlation. |
| Key Vault audit logs | Did the recipient successfully read the dummy secret at that vault? | Denied operations and duplicate events inflate results. Check result, caller and resource ID and deduplicate. |

The analyst owns source-health and correlation checks. Missing telemetry leaves the conclusion open. The platform owner reviews state exposure, inherited access and accidental deletion before deploying. Record effective permissions separately from the assignment scope.

## Detection, investigation and response

Version each KQL rule with its source contract, entity mappings, lookback, test IDs and false positives. Evaluate the ordered chain in T-05 against the negative controls. Group repeated alerts for the same principal and vault into one incident within the exercise window. Hunt backwards for prior grants and expected access. Use MITRE ATT&CK T1098.003 (Additional Cloud Roles) as a hypothesis for unexpected grants. A technique label alone cannot establish intent.

The analyst preserves the UTC timeline and records confidence, business impact and evidence gaps. The operator approves containment, removes the lab grant and verifies that the dummy read is denied. Record recovery and assign follow-up actions in the incident report. A planned Logic Apps playbook sends an incident reference to an approved destination, deduplicates by incident ID and surfaces delivery failures for manual handling. Preparation, detection, response, recovery and improvement follow [NIST SP 800-61 Rev. 3](https://csrc.nist.gov/pubs/sp/800/61/r3/final).

## Cost governance

Before onboarding, the owner approves a monthly ceiling and retention period. Forecast ingestion from daily billable GB by table, including duplicate destinations, plus retention and playbook runs. Compare weekly actuals with the approved forecast. Pause new lab sources if projected spend exceeds the ceiling and review with the owner before changing coverage.

## Foundation checklist

| Status | Item |
| --- | --- |
| DONE | Existing architecture, control matrix, incident template, editor settings and five distinct operational state keys reviewed. MIT license and notice supplied. |
| DONE | Bootstrap provider and data lookup prepared. Local inputs and state excluded from Git. |
| DONE | Workspace reuse decision recorded after read-only inspection. |
| DONE | Private GitHub repository created under the portfolio owner. Staged content and reachable history reviewed for sensitive files and commit email metadata. |
| DONE | Owner-authored resources, reviewed plan, operator-reported apply, live container and RBAC checks, remote state migration and readback, and repeat plan with exit code 0. |

# H-05 | Unusual Service Principal Activity

**Hunt type:** Telemetry readiness and bounded historical workload-identity investigation
**Business risk:** Misused application credentials can enable unauthorized authentication to cloud APIs independently of a user's session.
**Hypothesis:** A service principal may show unexpected successful destinations, a change in sign-in activity, or repeated failures consistent with credential misuse.
**Objective:** Check source quality and per-principal history before comparing activity, review observable resources and outcomes, and match the results to authorized lab activity where evidence exists.
**ATT&CK reference:** [T1078.004 · Cloud Accounts](https://attack.mitre.org/techniques/T1078/004/) describes the risk under investigation. Workload sign-in records alone do not establish use of that technique.
**Sources and permissions:** Canonical Other `AADServicePrincipalSignInLogs` through the Security Logs context under the operator's existing access. Microsoft Graph service principal readback verified current principal and resource identities. The workload table was not retested as a scoped SOC Reader.
**Expected behavior:** Authentication with the documented credential type to the intended API near an approved run.
**Suspicious indicators:** Repeated unexplained credential failures, an unfamiliar successful destination against a representative same-principal baseline, or activity outside an approved execution pattern.

## Execution and tests

The Azure Monitor Logs API returned a complete Security-context result on **2026-12-30 at 13:47:45 UTC**. The [versioned KQL](../../hunting/identity/h-05-unusual-service-principal-activity.kql) used locally supplied tenant and workspace inputs and scoped to **December 1–30, 2026 UTC**, with December 30 at 00:00 exclusive. Baseline ends at December 23 00:00 UTC and review starts at that time. The query compares only service principal sign-ins. Managed identities are recorded in a separate table and remain outside H-05. [Service principal sign-in logs](https://learn.microsoft.com/en-us/entra/identity/monitoring-health/concept-service-principal-sign-ins) · [Table reference](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/aadserviceprincipalsigninlogs)

1. Use `CreatedDateTime` for the event window and pad the `TimeGenerated` filter at its boundaries. Validate the tenant, principal ID, client app ID, native event ID and destination app/tenant keys. Deduplicate identical native event IDs and exclude IDs with conflicting event time, identity, destination, result or credential type.
2. Normalize status using `ResultType` and `ResultSignature` with conflicting values classified as unknown. Compare successful target app and resource-owner tenant pairs for the **same service principal**. Keep failures visible separately. `AADTenantId` identifies the observed directory.
3. Require at least **10 usable events on at least 3 active baseline days per principal** before treating a resource or frequency comparison as more than an observation. The hunt uses this floor for descriptive screening only. Report zero- or sparse-baseline observations with their sample size and avoid scoring anomalies.
4. Resolve original principal and resource service principal IDs with current Graph metadata, check client app and destination app ID agreement, and compare the events against lab evidence. Review the failure and the next success on the same principal and destination. Native parity check: The documented Graph beta service-principal filter returned HTTP 200 and the same **22 event IDs**, three principals and three UTC dates. This confirms parity for the sampled query window. [Microsoft Graph service-principal sign-in query](https://learn.microsoft.com/en-us/graph/api/signin-list?view=graph-rest-beta)

**Synthetic control passed.** The [14-row fixture](../../tests/hunting/h-05-service-principal-sign-ins.fixture.kql) produced 12 in-window, in-tenant rows, seven retained events and two review-only successful destinations. Assertions checked duplicate and conflicting event IDs, missing principal and resource fields, wrong tenant, exclusive end time, conflicting outcome labels, failure-only resource exclusion, and sparse or absent principal baselines.

## Observed results

All **22 source rows** were retained. All had native event ID, service principal object ID, client app ID, destination app and resource-owner tenant, destination service principal ID, IP and initiation time. No repeated event IDs or conflicting records were observed. The usable history covers **three UTC dates**. Of the 22 sign-ins, **21 succeeded, one failed and none had an unknown outcome**.

| Principal | Baseline: rows / active days | Review: rows / active days | Observed outcome and destination |
| --- | ---: | ---: | --- |
| SP-1 · application | 2 / 1 | 0 / 0 | Two federated successes on Dec 14, one to Azure Resource Manager and one to Azure Key Vault, about four seconds apart. |
| SP-2 · identity-governance certificate app | 0 / 0 | 16 / 1 | 15 successes and one failure to Microsoft Graph during a 15-minute window on Dec 23. |
| SP-3 · GitHub federated workflow app | 0 / 0 | 4 / 2 | Four federated successes to Azure Resource Manager on Dec 23–24. |
| **Total** | **2 / 1** | **20 / 2** | No principal met the minimum baseline for frequency or resource-anomaly assessment. |

Two principal/destination pairs were observed only in the review window. Both principals made their first observed sign-ins in the review window. Their earlier destination patterns are unknown. Successful sign-in to a resource identifies the authentication target. Confirmation of a subsequent ARM operation, Graph change or Key Vault secret read requires its own audit evidence.

## Findings and limitations

- **SP-2 · Expected Lab Activity for the Graph workload, single failure reviewed.** The sign-ins match the documented certificate-authenticated identity-governance app by current object and client app IDs. Microsoft Graph was its only observed destination. At 21:37:53 UTC the service returned **AADSTS700027**, which Microsoft describes as client-assertion signature validation failure. The same principal next succeeded against the same target from the same observed IP **21.561 seconds later**. Fifteen successes were observed from that IP and there was no second failure in the window. The sequence is consistent with the documented certificate work. The exact cause or triggering request for the failed assertion remains unverified. [Microsoft error-code reference](https://learn.microsoft.com/en-us/entra/identity-platform/reference-error-codes) · [Project 02 certificate runbook](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture/blob/main/terraform/stacks/05-identity-governance/README.md#local-certificate-authentication) · [Project 02 access review validation](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture/blob/main/evidence/T-09-terraform-monthly-access-review/README.md)
- **SP-3 · Expected Lab Activity.** All four ARM authentications used federation. The principal matched the documented GitHub workload application. The Dec 23 23:27:16 UTC and Dec 24 15:04:00 UTC rows align with the initial and re-verification runs in the project evidence. The other two rows have the same observed credential and destination pattern. [Project 02 workload identity verification](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture/blob/main/evidence/T-11-workload-identity-oidc/README.md)
- **SP-1 · Inconclusive purpose.** Graph resolved the enabled application and both target service principals. The two sign-ins shared the same observed IP and used federation. A matching workflow or owner justification was not established from the reviewed project evidence. One active day is too little to infer a steady resource-use pattern.

**Overall classification: Insufficient Telemetry for anomaly detection.** Confidence is high in the source counts and app/destination matches, and low in any inference about changed behavior. The configured workload feed is sparse. The historical review supports attribution of the documented lab applications and assessment of the isolated failure. Exhaustive workload coverage and anomalous activity outside the sampled history remain unassessed.

**Recommended actions:** Validate SP-1 ownership and its expected ARM and Key Vault audiences with the workload owner. Reassess the baseline when each in-scope principal has representative activity across multiple days. Verify scoped workload-table access in an authorized SOC Reader context before relying on the feed operationally.

**Detection improvement opportunity:** Keep failure outcome and resource/credential type as investigation pivots. Assess repeated assertion failures or a successful destination outside a representative same-principal baseline before proposing an alert. Account for planned certificate validation and hosted federation egress to reduce false positives. See the [detection improvement backlog](README.md#detection-improvement-backlog).

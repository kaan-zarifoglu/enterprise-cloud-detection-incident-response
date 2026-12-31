# H-08 | Historical Identity-to-Secret Correlation

**Hunt type:** Historical lifecycle investigation
**Business risk:** A recently granted role can enable an identity to retrieve a secret. A nearby sign-in, a role assignment to a different recipient or a read attempt by another principal can lead to incorrect attribution.
**Hypothesis:** Historical events can establish one or more identity-to-secret lifecycles when directory tenant, actual principal, vault and secret scope, event order and removal match.
**Objective:** Compare the interactive T-05 path with a separate workload authentication path and explain independent grants and denied requests.
**ATT&CK reference:** [T1555.006 · Cloud Secrets Management Stores](https://attack.mitre.org/techniques/T1555/006/) describes the risk under investigation. The verified historical chain was an authorized lab probe.
**Sources and permissions:** Canonical Other `SigninLogs`, `AADManagedIdentitySignInLogs` and `AADServicePrincipalSignInLogs`; Security and Management `AzureActivity`; Security `AZKVAuditLogs`. The operator used existing table access and a directory read to verify the Azure Key Vault application audience.
**Expected behavior:** Exact-scope grant to the approved caller, matching Key Vault authentication, the planned read and removal of the temporary assignment.
**Suspicious indicators:** Unexplained success after a new secret-read grant, caller or resource mismatch, and temporary access with no observed cleanup.

## Execution and tests

The Azure Monitor Logs API returned complete results from the Security context on **2026-12-30 at 14:24:41 UTC**. The report window is **2026-12-01 00:00 UTC** inclusive through **2026-12-30 14:10 UTC** exclusive. Sign-in and grant lookbacks include the preceding 30 minutes at the start boundary. Reads are scoped to the lab vault. The [renderer](../../hunting/correlation/Render-H08.ps1) combines [H-08 KQL](../../hunting/correlation/h-08-historical-identity-to-secret.kql), H-03 lifecycle data and H-06 normalized read data with the approved workspace, tenant, pilot, vault and audience inputs. It produces KQL locally.

1. Deduplicate same-channel Entra sign-in records by directory tenant and event ID, retaining consistent successful observations. Keep interactive user, managed identity and service principal channels distinct. Preserve the granting actor separately from the grant recipient and data-plane caller.
2. Allow a recent grant/read pair only for supported built-in secret-read roles, the same tenant and principal, the exact vault or versionless secret scope, and an HTTP 200 read after the grant within 30 minutes. Exclude an assignment with an earlier removal or a later write that supersedes it before the read. Link removal by the exact assignment ID from H-03. Record the known outcome when H-06 has an authorization flag.
3. Test the interactive pilot sequence using **successful interactive sign-in → Key Vault Secrets User grant → read**, with a 30-minute sign-in-to-read bound. Test the workload sequence separately using **grant → successful workload sign-in for the verified Key Vault audience → read**. A denied request remains an investigation pivot.
4. Use the [token verification query](../../hunting/correlation/h-08-managed-token-validation.kql) on the historical managed-identity observations. Match tenant, principal, Key Vault audience and time, then compare the Vault `uti` claim to the Entra `UniqueTokenIdentifier` inside the query. The verification returns only whether the recorded identifiers were present and equal. [Managed identity sign-in schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/aadmanagedidentitysigninlogs) · [Interactive sign-in schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/signinlogs)

**Synthetic control passed.** The [16-scenario fixture](../../tests/hunting/h-08-identity-to-secret.fixture.kql) returned six valid grant/read pairs, one interactive chain, one workload chain and two later removals. The assertions retain the denied pivot and reject mismatched tenants, actors/recipients, vaults, secrets, role types, read outcomes, event order and time bounds. The matched grant/read records lacking an eligible sign-in remained partial pairs, including wrong audience, wrong tenant, post-read and conflicting sign-in observations.

## Observed results

| Measure | Result |
| --- | ---: |
| Interactive sign-in rows / distinct eligible successes | 345 / 249 |
| Eligible interactive successes for the T-02 pilot | 39 |
| Managed identity sign-in rows / distinct eligible successes | 2,171 / 2,154 |
| Service principal sign-in rows / distinct eligible successes | 22 / 21 |
| Verified successful role writes scoped to lab vault or secret | 4 |
| Later successful delete events / assignment IDs removed | 5 / 4 |
| Historical SecretGet requests / successful reads / denied | 2 / 1 / 1 |
| Matching grant/read pairs | 1 |
| Complete interactive pilot chains | 0 |
| Complete workload chains with a later assignment removal | 1 |

### Verified workload lifecycle

| UTC on 2026-12-28 | Stage | Evidence |
| --- | --- | --- |
| 07:30:44.774 | Grant | The grant actor assigned **Key Vault Secrets User** to the managed-identity recipient at the exact dummy-secret scope. |
| 07:32:22.046 | Managed identity authentication | The same recipient and directory tenant received a successful sign-in result for the verified Azure Key Vault audience. |
| 07:32:22.196 | SecretGet | The same caller read the same dummy secret with HTTP 200 and RBAC authorized, **97.422 seconds after the grant** and about **150 milliseconds after the sign-in**. The recorded token identifiers were equal. |
| 07:44:04.330 | Removal | A successful delete for the same assignment followed the read. |

The separate test identity also had a successful Key Vault managed-identity sign-in at **07:32:22.615 UTC**. A request using the matching recorded token identifier returned **HTTP 403 with RBAC authorization false** about **159 milliseconds later**. Both Key Vault events recorded `ResultType=Success`. The HTTP status and authorization flag distinguish content access. [T-04 read and denial evidence](../../evidence/T-04-lab-key-vault-secret-get/README.md) · [T-21 private-client probe](../../evidence/T-21-key-vault-audit-logging/README.md#secretget-ingestion-and-screenshots)

### Independent changes

- **Two later secret-scope custom grants** were issued to cleanup identities at 08:00:44 and 08:08:49 UTC, after the 07:32 read. Both assignments were removed. The second had two distinct successful delete events. Their purpose is documented by the later delete workflow and there is no linked content read for either. [H-06](h-06-abnormal-secret-access-patterns.md) · [T-21 approved cleanup](../../evidence/T-21-key-vault-audit-logging/README.md#approved-cleanup)
- **The interactive pilot received vault-scoped Reader** at 21:07:12 UTC. Its management-plane role had zero secret-read data actions. It was granted to a different principal after the successful read and was removed later that evening. No successful SecretGet could be linked to the interactive pilot. [T-03 live pilot grant](../../evidence/T-03-lab-key-vault-role-assignment/README.md#live-pilot-grant-through-the-security-activity-route)

## Findings and follow-up

**Expected Lab Activity** with high confidence for the successful workload lifecycle and the denied control. Both recorded token checks matched, while the two callers received different data-plane decisions. A removal event establishes removal of the assignment in the historical log. A post-removal authorization attempt for the same caller and secret would be a separate verification. The result is limited to the lab vault, observed feeds, known built-in data roles and bounded time window. Older, inherited, group-based and custom authorization paths remain outside the positive match contract.

**Interactive T-05 historical result: No Matching Activity** for the complete pilot sequence in this window. The separate positive live T-05 scheduled run, alert, incident and cleanup remain open. No new workload sign-ins, secret reads, authorization tests or Azure mutations were performed in H-08. [Phase 03 closeout](../../docs/phase-03.md#portfolio-closeout) · [T-05 evidence](../../evidence/T-05-identity-to-secret/README.md)

**Detection improvement opportunity:** Retain workload grant-to-read correlation as a separate review candidate from T-05. Require known workload source access and test coverage for successful authentication followed by denied authorization, duplicate recordings, exact scope and grant removal. Use token equality when both sources retain comparable identifiers. The historical workload result supports investigation triage, with scheduled behavior and false-positive rates still to establish. See the [detection improvement backlog](README.md#detection-improvement-backlog).

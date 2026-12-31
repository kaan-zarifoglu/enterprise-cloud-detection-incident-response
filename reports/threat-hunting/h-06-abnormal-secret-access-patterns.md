# H-06 | Abnormal Secret Access Patterns

**Hunt type:** Historical review and baseline readiness
**Business risk:** Unusual secret reads can expose application credentials. A new caller, broad secret access or reads following a new grant can warrant investigation.
**Hypothesis:** Historical vault telemetry may show more frequent reads, more secrets per caller, a previously unseen caller, or use of a secret after a permission change.
**Objective:** Compare secret-content request frequency and breadth across two windows, distinguish denied attempts, and validate the scope and sequence for any recent matching grant.
**ATT&CK reference:** [T1555.006 · Cloud Secrets Management Stores](https://attack.mitre.org/techniques/T1555/006/) describes the risk under investigation. The classified read matched an authorized lab probe.
**Sources and permissions:** Security `AZKVAuditLogs` and Security/Management `AzureActivity` through the operator's existing Logs access. ARM read access was used only for the audit table's metadata.
**Expected behavior:** Approved probe identities request the dummy secret, the permitted caller succeeds, and the denied control and subsequent cleanup are recorded.
**Suspicious indicators:** Unexplained successful reads, reads across several secrets by the same caller, repeated denials, or reads following an unexpected grant to the actual caller.

## Execution and tests

The Azure Monitor Logs API returned a complete Security-context result on **2026-12-30 at 13:58:01 UTC**. The [versioned H-06 KQL](../../hunting/key-vault/h-06-abnormal-secret-access-patterns.kql) used **2026-12-01 00:00 UTC** inclusive through **2026-12-30 13:56 UTC** exclusive. The baseline ended at **2026-12-28 00:00 UTC**, when the review window began. The read-only ARM check returned a 30-day Analytics and total retention setting. The query included all vaults visible in the Security audit table. Only the lab vault returned rows. [Azure Key Vault audit schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azkvauditlogs)

1. Establish coverage from all audit operations. Count secret-content access attempts using `SecretGet`. Use `HttpStatusCode` and `IsRbacAuthorized` for outcome classification. Keep authorization conflicts, denied reads, ARM metadata requests, version listing, notifications and deletion distinguishable. Use log-row counts for this dataset.
2. Extract caller and directory tenant from the token claims. Normalize different versions of the same secret to one key using the vault ARM ID and the versionless request path. Keep audit rows with an unresolved tenant, caller or path visible for review.
3. Compare attempts, successes and versionless secret counts per caller and vault. For the grant pivot, import only historically attributed grants from the [H-03 lifecycle query](../../hunting/azure/h-03-unexpected-privilege-assignments.kql). Require the same tenant and recipient, exact vault or versionless secret scope, a built-in secret-read data role, a preceding write within 24 hours, and no observed assignment deletion before the read. The query's empty `GrantHistory` binding is usable for audit-only review. Replace it with the projected H-03 `Grant` rows and load H-03 from one day before the H-06 window when reproducing the correlation.
4. Review the other secret operations by normalized path, caller and UTC time. Cross-check the positive and negative probe outcomes and cleanup against existing T-04 and T-21 evidence.

**Synthetic control passed.** The [fixture](../../tests/hunting/h-06-secret-access.fixture.kql) supplied 11 audit rows and eight grant candidates. The query returned eight in-window `SecretGet` rows and one qualifying recent grant. The test covered version normalization, same-name secrets in different vaults, ambiguous caller tenant claims, unrelated operations, exclusive end time, RBAC denial and conflicting success flags, wrong tenant or scope, a removed grant, a write after access, a management-plane Reader role and a grant older than 24 hours.

## Observed results

| UTC window | Audit rows | UTC dates with audit rows | SecretGet attempts | Successful | RBAC denied | Distinct targeted secrets |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline · Dec 01 through Dec 27 | 30 | 1 | 0 | 0 | 0 | 0 |
| Review · Dec 28 through Dec 30 at 13:56 | 73 | 3 | 2 | 1 | 1 | 1 |

All baseline rows had event timestamps on December 27 between 22:18 and 22:41 UTC. The latest review row was December 30 at 12:13:32 UTC. The zero-read baseline covers one short observed audit interval. A representative access frequency and historical caller allowlist remain unknown.

| UTC, Dec 28 | Caller | Secret | Outcome | Recent grant context |
| --- | --- | --- | --- | --- |
| 07:32:22.196 | P-1 · test reader | Lab dummy secret | HTTP 200, RBAC authorized | One exact-scope Key Vault Secrets User assignment at 07:30:44.774, **97.422 seconds** before the read. The exact assignment was later removed at 07:44:04.330. |
| 07:32:22.774 | P-2 · separate denied control | Same dummy secret | HTTP 403, RBAC denied | The caller object ID differed from P-1, and this event was excluded from successful-read matching. |

Both audit rows had `ResultType=Success`. Both resolved to the expected tenant and versionless scope, with populated audit correlation and distinct caller object IDs. Each caller attempted one secret, one time. Both callers were absent from the sample baseline, which contained no secret reads. T-04 and T-21 support attribution of the two outcomes to the private-client test. [T-04 read and denial evidence](../../evidence/T-04-lab-key-vault-secret-get/README.md) · [T-21 probe readback](../../evidence/T-21-key-vault-audit-logging/README.md#secretget-ingestion-and-screenshots)

### Related operations

- **Version listing:** One HTTP 403 `SecretListVersions` event at 07:43:00 UTC targeted the same dummy secret, with RBAC authorization false. The caller and exact scope matched the first temporary cleanup assignment, which was created later at 08:00:44 UTC. This endpoint lists versions and their metadata. [Microsoft Key Vault Get Secret Versions](https://learn.microsoft.com/en-us/rest/api/keyvault/secrets/get-secret-versions/get-secret-versions?view=rest-keyvault-secrets-2025-07-01)
- **Deletion:** The same cleanup caller had six HTTP 403 `SecretDelete` attempts. Five rows reported RBAC authorization false and one reported true, so the HTTP denial count is broader than RBAC denials. A different cleanup caller completed the documented soft delete at 08:13:27 UTC with HTTP 200. The exact caller and secret scope linked the first caller to the 08:00:44–08:01:53 temporary assignment. Five denied delete requests landed during that interval and one preceded the grant. The 403 with RBAC authorization true had no address-authorization flag. The successful delete matched the second caller's temporary assignment, which ran from 08:08:49 through 08:14:40 UTC. [Approved cleanup and soft-delete evidence](../../evidence/T-21-key-vault-audit-logging/README.md#approved-cleanup)
- **Other audit operations:** Seven `SecretResourceGet` rows and one `SecretResourcePut` row used ARM request paths. The review also saw two expiry-related Event Grid notifications. The secret-content read count uses only `SecretGet`.

## Findings and follow-up

**Expected Lab Activity** for both secret-content attempts, with high confidence from the audit fields, exact grant association and independent probe evidence. The repeatable query found no additional `SecretGet` rows or wider successful secret breadth in the visible dataset.

**Insufficient Telemetry** for an abnormal access baseline. The single observed baseline audit day, two reads and one target secret provide little evidence about routine volume, usual callers or behavior in other vaults. The grant correlation evaluates recent, direct assignments for supported built-in roles in the observed feeds. Older, inherited, group-based, or custom grants and access-policy authorization require separate context.

**Recommended actions:** Preserve a representative baseline per covered vault before comparing frequency or identifying a new caller. Keep HTTP outcome and the authorization flags together, and retain known test and cleanup context when reviewing denied operations.

**Detection improvement opportunity:** Use successful content reads as their own signal. Keep failed read/metadata and cleanup operations as separate investigation context, and add exact tenant, caller, versionless scope and grant chronology only when those fields are trustworthy. See the [detection improvement backlog](README.md#detection-improvement-backlog).

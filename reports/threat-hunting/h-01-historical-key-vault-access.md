# H-01 | Historical Key Vault Access

**Type:** Historical investigation
**Business risk:** Temporary Azure RBAC grants can enable unauthorized access to sensitive secrets.
**Hypothesis:** Historical secret reads can be attributed to a preceding effective grant or need a separate explanation.
**Objective:** Resolve the caller, access outcome, preceding grants, later removals and unrelated grants within the lab scope.
**ATT&CK reference:** [T1555.006 · Cloud Secrets Management Stores](https://attack.mitre.org/techniques/T1555/006/) describes the access behavior under investigation.
**Sources and permissions:** Security and Management `AzureActivity`, Security `AZKVAuditLogs` and operator read access for the separate current RBAC scope check. Investigators need query access to each table.
**Expected behavior:** Known test identities, documented dummy-secret reads and cleanup.
**Suspicious indicators:** Unexplained HTTP 200, a caller or scope outside the approved test, or a temporary assignment without a later verified removal.

## Execution evidence

The first hunt reviewed historical grants, removals and `SecretGet` calls on the lab Key Vault. It ran from the Security workspace at **17:28–17:29 UTC on 2026-12-29**, using event times from **2026-12-22 17:00 UTC** inclusive through **2026-12-29 17:00 UTC** exclusive. Phase 03's live three-stage T-05 exercise remains open pending an approved private client path. [Live runbook](../../tests/detections/t-05-live-runbook.md#current-private-path-check)

## Findings

| Question | Observed |
| --- | --- |
| Who read the dummy secret? | Security returned one HTTP 200 read and one HTTP 403 attempt. Both had valid caller and tenant claims and a resolvable secret scope. The 200 matches the known managed-identity probe and the exact secret-scope Key Vault Secrets User assignment **97.422 seconds** earlier. The 403 came from the separate denied test identity. Both audit rows had `ResultType=Success`. The HTTP status and `IsRbacAuthorized` distinguished the outcomes. |
| Were other grants used to read the secret? | There were four verified successful writes. The other three were two historical temporary secret-scope grants and one vault-level Reader grant for the interactive pilot. The Reader grant had no secret-read data actions. The observed HTTP 200 pairs with the managed identity's Key Vault Secrets User grant. |
| Were the grants removed? | All four assignment IDs had a later successful delete in the same window. Five distinct successful delete events covered those four IDs. The historical service-principal assignment used in the deletion exercise had two success events for the same assignment ID about one second apart. |
| What did the current vault-scope RBAC check show? | The vault-scope query, including inherited assignments, returned four inherited Owner assignments and one inherited User Access Administrator assignment. It returned no direct vault assignment. This query does not inventory every secret's child scope or establish the business justification for inherited roles. |

Management supplied 18 scoped Activity event rows and Security supplied four. Each feed had distinct nonempty event IDs within its own result. Deduplication by the native event ID across feeds left 18 lifecycle events. Of those, eight were assignment-write start or success events and ten were assignment-delete start or success events. No failed lab-scope write was observed in this window. [T-03 grant validation](../../evidence/T-03-lab-key-vault-role-assignment/README.md) · [T-04 read validation](../../evidence/T-04-lab-key-vault-secret-get/README.md) · [T-21 cleanup evidence](../../evidence/T-21-key-vault-audit-logging/README.md#approved-cleanup)

The observed successful read is explained by the documented test. The denied caller differs from the successful reader. This hunt leaves older activity, other vaults and the membership or authorization of inherited roles outside its scope. The managed-identity probe does not provide the interactive sign-in leg required for the full T-05 exercise.

## Classification and follow-up

**Expected Lab Activity** with high confidence for the observed HTTP 200, the separate expected 403 and the tracked grant/removal lifecycle. Existing T-03 and T-04 evidence ties the successful read to the managed-identity probe at the same secret scope. Three other grants were considered as alternatives. They have no observed linked successful read in this sample. The vault-level Reader role had no secret-read data actions. Inherited role approvals and effective access for child scopes outside the query remain unassessed. A failed lab-scope grant write was unobserved, so the open T-03 live negative control remains open.

See the [detection improvement backlog](README.md#detection-improvement-backlog) for recommended follow-up. The 2026-12-29 recorded execution was reviewed from documented results and related test evidence.

## Reproduction

Run the [versioned lifecycle query](../../hunting/key-vault/h-01-historical-key-vault-access.kql) in Security with the local lab vault ARM resource ID and the Management workspace identifier. Set the client range to include the saved fixed UTC bounds.

For grant resolution, reuse [T-03](../../detections/azure/t-03-lab-key-vault-role-assignment.kql) on the deduplicated event set. Match the request and successful write before extracting the recipient and role. Check subsequent successful deletes by the exact assignment resource ID. For reads, inspect both HTTP 200 and 403 before applying the [T-04 success filter](../../detections/key-vault/t-04-lab-key-vault-secret-get.kql). Correlate using the tenant, grant recipient, actual caller, versionless scope and event order.

# H-03 | Unexpected Privilege Assignments

**Hunt type:** Historical and hypothesis-driven investigation
**Business risk:** An Azure RBAC change can grant access delegation, data modification, or visibility beyond the recipient's approved need.
**Hypothesis:** Historical role assignments may include an unexpected privileged recipient, a self-assignment, an unnecessarily broad scope or a temporary assignment without verified removal.
**Objective:** Resolve the granting actor, recipient, role, exact scope and later deletion, then compare the evidence with documented project activity.
**ATT&CK reference:** [T1098.003 · Additional Cloud Roles](https://attack.mitre.org/techniques/T1098/003/) describes the risk under investigation. Attribution to adversary activity is unconfirmed.
**Required sources and permissions:** Security and Management `AzureActivity` query access, ARM read access to role assignments and definitions, and directory read access for the specific documented Sentinel service principal check.
**Expected behavior:** Resource- or container-scoped grants tied to approved infrastructure provisioning, operational access or short-lived tests.
**Suspicious indicators:** Unexplained access-delegation roles, data-write self-grants without a recorded reason, unexpected principals or broad scopes, and temporary grants with no later verified removal.

## Execution and tests

The Azure Monitor Logs API returned a complete Security-context query on **2026-12-30 at 13:19:48 UTC**, for `TimeGenerated` from **2026-12-01 00:00 UTC** inclusive through **2026-12-30 00:00 UTC** exclusive. The [versioned KQL](../../hunting/azure/h-03-unexpected-privilege-assignments.kql) used Security plus Management to retain the broader existing feed and verify overlap. It limited scope to the direct role-assignment write/delete operations. The returned RBAC activity spans December 20–28 UTC.

1. Deduplicate identical native events across the feeds by populated `EventDataId`. Preserve the source and stage counts and report failed writes separately.
2. Join each successful write to its earlier request using correlation ID, exact assignment ID, actor and directory tenant. Derive the target scope from the assignment ID, verify the authorization and request scopes, and leave an ambiguous or absent request unresolved.
3. Link a later successful delete by exact assignment ID and tenant before the next observed successful write for that assignment. Keep distinct delete events even when they refer to one assignment.
4. Resolve observed role definitions by ARM GET and check the same assignment IDs for current presence. Use current metadata as a separate observation when the historical log lacks recipient or role fields. Compare with the existing approval and deployment evidence. [Microsoft Azure RBAC Activity Log guidance](https://learn.microsoft.com/en-us/azure/role-based-access-control/change-history-report) · [Azure role assignment model](https://learn.microsoft.com/en-us/azure/role-based-access-control/role-assignments)

**Synthetic control passed.** The [18-row fixture](../../tests/hunting/h-03-rbac-lifecycle.fixture.kql) returned six grant completions, three matched grant requests, one linked delete and two unmatched deletes. Assertions also verified rejection of a failed write, preservation of conflicting payloads as unresolved, actor and assignment mismatch, removal in a different tenant, and removal before a later grant. A duplicate completion shared the same native event ID across the two sources and produced a single grant.

## Observed results

| Measure | Result |
| --- | ---: |
| Management / Security input rows | 54 / 4 |
| Unique native events after removing cross-feed repeats | 54 |
| Assignment writes by stage | 21 starts, 18 successful completions, 3 failures |
| Assignment deletes by stage | 6 starts, 6 successful completions |
| Successful grants attributed from historical request | 16 of 18 |
| Successful grants at resource or child-resource / resource-group scope | 17 / 1 |
| Successful grants at subscription or management-group scope | 0 |
| Grants with a linked later delete / linked delete records | 5 / 6 |
| Successful delete records without a matched earlier grant | 0 |
| Current exact assignment readback | 13 returned HTTP 200, 5 returned RoleAssignmentNotFound |

One historical actor, **P‑1**, was present on all 18 successful writes. The table keeps that actor distinct from the target principals, including when both fields resolve to P‑1. Aliases represent only this report. Dates and times are UTC. A dash in the delete column means no later successful delete was linked in the window.

| Grant | Completion | Role and scope | Grant actor → recipient | Linked deletes |
| --- | --- | --- | --- | ---: |
| AS‑1 | Dec 20 14:45:20 | Storage Blob Data Reader · Corp blob container | P‑1 → P‑2, service principal | — |
| AS‑2 | Dec 20 22:17:44 | Log Analytics Data Reader · Security workspace | P‑1 → P‑3, group | — |
| AS‑3 | Dec 21 18:55:27 | Reader · Corp resource group | P‑1 → P‑4, service principal | — |
| AS‑4 | Dec 22 09:50:11 | Storage Blob Data Contributor · Project 02 state container | P‑1 → P‑1, user confirmed by readback | — |
| AS‑5 | Dec 24 12:46:54 | Log Analytics Reader · Management workspace | P‑1 → P‑5, service principal confirmed by readback | — |
| AS‑6 | Dec 24 14:40:22 | Storage Blob Data Reader · same container as AS‑4 | P‑1 → P‑6, user | 1 |
| AS‑7 | Dec 26 11:17:25 | Storage Blob Data Contributor · Project 03 state container | P‑1 → P‑1, user confirmed by readback | — |
| AS‑8 | Dec 26 13:42:38 | User Access Administrator · Security workspace, role resolved by current ARM readback | P‑1 → Sentinel service principal, current readback | — |
| AS‑9 | Dec 26 13:42:40 | User Access Administrator · SecurityInsights solution, role resolved by current ARM readback | P‑1 → same Sentinel service principal, current readback | — |
| AS‑10 / AS‑11 | Dec 26 14:04:18–19 | Microsoft Sentinel Reader · solution and Security workspace | P‑1 → P‑7, group | — |
| AS‑12 / AS‑13 | Dec 27 16:16:44–45 | Microsoft Sentinel Responder · Security workspace and solution | P‑1 → P‑8, group | — |
| AS‑14 | Dec 27 18:10:58 | Custom conditional log reader · Management workspace | P‑1 → P‑7, group | — |
| AS‑15 | Dec 28 07:30:44 | Key Vault Secrets User · lab secret | P‑1 → P‑9, service principal | 1 |
| AS‑16 | Dec 28 08:00:44 | Historical custom definition unavailable by ARM · lab secret | P‑1 → P‑1, user | 1 |
| AS‑17 | Dec 28 08:08:49 | Historical custom definition unavailable by ARM · lab secret | P‑1 → P‑10, service principal | 2 |
| AS‑18 | Dec 28 21:07:12 | Reader · lab vault | P‑1 → P‑6, user | 1 |

All six linked delete records had P‑1 as deleting actor. The five removed assignment IDs (AS‑6 and AS‑15 through AS‑18) were absent on exact ARM readback. The double delete for AS‑17 was two distinct successful records for the same assignment ID. The three historical failed writes did not enter the successful-grant set. Their presence does not close the separate T‑03 live failed-write control at the lab scope.

## Findings and limitations

- **AS‑8 and AS‑9 · Benign Administrative Activity.** These are access-delegation grants at two Sentinel resources. Both currently resolve to **MTP Unified RBAC**, the Sentinel service principal already recorded at the workspace. The successful writes align with the approved 13:42–13:43 Sentinel onboarding. Neither historical request matched with a usable recipient and role, so current ARM and directory metadata supply that identification. The role assignment evidence establishes access-delegation capability at these scopes. It does not show subsequent use. [T‑08 onboarding](../../evidence/T-08-sentinel-onboarding/README.md) · [T‑09 SOC RBAC](../../evidence/T-09-soc-rbac/README.md) · [T‑14 approved apply](../../evidence/T-14-terraform-apply/README.md)
- **AS‑4 and AS‑7 · two active data-write self-assignments.** The same user granted and received Storage Blob Data Contributor on two separate blob containers. Both exact assignments are still present. Neither assignment has a description or condition. Both exact scopes match the documented Project 02 and Project 03 state containers. Project 02's dated bootstrap evidence records the same role, container scope and authenticated bootstrap principal on December 22. Project 03 records the equivalent container-scoped state writer. The live readback and earlier evidence support **Benign Administrative Activity** for AS‑4 and AS‑7. The historical assignment IDs were not independently matched against Terraform state. [Project 02 bootstrap evidence](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture/blob/main/evidence/T-01-state-backend-isolation/README.md) · [T‑00 state backend](../../evidence/T-00-state-backend-isolation/README.md) · [Azure built-in role definitions](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles)
- **Known lab and SOC changes.** The temporary AS‑6 grant and removal match the role, container and 14:40–14:44 UTC times in Project 02's cross-container test. AS‑10 through AS‑13 align with the documented Sentinel Reader and Responder rollout. AS‑14 matches the conditional table-reader pattern for Management Activity access. The current custom role contains workspace read/query actions and a table-data read action, with a condition on the assignment. AS‑15 through AS‑18 align with prior probe and Reader-grant evidence. Historical definitions AS‑16 and AS‑17 returned RoleDefinitionDoesNotExist, consistent with the recorded lab cleanup. [Project 02 cross-container test](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture/blob/main/evidence/T-01-state-backend-isolation/07-cross-container-access-test.md) · [T‑09 SOC RBAC](../../evidence/T-09-soc-rbac/README.md) · [T‑20 Activity access](../../evidence/T-20-azure-activity-access/README.md) · [T‑21 Key Vault cleanup](../../evidence/T-21-key-vault-audit-logging/README.md#approved-cleanup) · [T‑03 pilot grant](../../evidence/T-03-lab-key-vault-role-assignment/README.md#live-pilot-grant-through-the-security-activity-route)

**Classification: Benign Administrative Activity and Expected Lab Activity for the prioritized changes.** Confidence is high in the lifecycle counts and exact ARM readback, and moderate to high in the purpose assessment where supported by dated project evidence. The review found no unexplained privileged grant among the prioritized changes. Exact approval records for other routine read grants, including AS‑1, AS‑3 and AS‑5, were outside that attribution. The query sampled the two configured feeds within a fixed window and observed no successful subscription- or management-group-level grants. Existing inherited permissions, management-group-level logging coverage, role definition change events, eligible PIM assignments, and Microsoft Entra directory-role changes were outside this test. Resource-level audit results cannot establish tenant-wide effective access.

**Recommended action:** Keep the bootstrap and approved-change references with the privileged grants. Preserve current ARM readback as supporting evidence for grants with missing historical payloads. Require a recorded owner and purpose for future privileged grants and investigate cases where those details cannot be established.

**Detection improvement opportunity:** Prioritize access-delegation grants and write-capable self-assignments for scope-aware review. Use stable role definition IDs and exact assignment scopes, maintain change context for documented Sentinel onboarding, and keep an explicit queue for missing grant payloads. See the [detection improvement backlog](README.md#detection-improvement-backlog).

# T-09 | SOC RBAC baseline

Captured 2026-12-26 using Azure role and Entra group readback. A security-enabled, mail-disabled Project 01 group with zero direct members is assigned Log Analytics Data Reader at the Security workspace. Workspace access also shows inherited Owner and root User Access Administrator assignments. These elevated identities are unsuitable for least-privilege testing.

The subscription returned the built-in role definitions used in the [access design](../../docs/phase-01.md#soc-access-design). Positive and negative tests with dedicated, approved identities remain pending under T-10.


## Phase 01D preflight

The post-onboarding role inventory confirmed the existing Log Analytics Data Reader assignment and zero direct members in `sg-azure-soc-log-readers`. The two proposed Sentinel group names returned zero matches. The workspace also showed a User Access Administrator assignment to the application service principal displayed as `MTP Unified RBAC`. This was observed during readback and is outside the proposed Project 03 role assignments.

The provider preparation reused the AzureAD 3.10.0 lock from the identity project. The installed provider schema confirmed the `azuread_group` and client configuration arguments. Formatting and validation passed. A live plan after adding the provider and client lookup returned exit code 0 with no changes.

## Reader group draft and pilot baseline

Terraform validated the owner-authored group draft. A read-only preview returned exit code 2 with one addition, the dedicated reader group, and zero changes or deletions. The existing Sentinel onboarding refreshed successfully. The new data source resolved `SecurityInsights(law-alz-security-weu)` in the Security resource group. The planned role assignments target the Workspace and SecurityInsights solution separately.

The existing Project 02 pilot is an enabled Member account with four transitive group memberships and zero direct Entra directory-role assignments. No Azure grants matched the pilot or its transitive groups at either the Security or Management workspace, including inherited assignments. No direct matches were found at the Sentinel solution. This was the read-only baseline before the reader rollout.

## Reader role assignment preview

A read-only Terraform plan against the Phase 01 remote backend returned exit code 2 with three additions, zero changes and zero deletions. The plan proposed the dedicated Entra security group and two Microsoft Sentinel Reader grants to that group. The verified scopes were the Security Log Analytics workspace and its separate SecurityInsights solution. The existing onboarding resource refreshed without changes. The group draft omitted the optional members argument, and the plan did not contain a pilot membership grant. Formatting and validation passed. No saved plan or deployment was created.

## Saved reader rollout plan

On 2026-12-26 at 14:02 UTC, formatting and validation passed. The proposed group name returned no matches in Entra. Terraform acquired and released the Phase 01 state lock and saved `soc-sentinel-readers.tfplan` in the monitoring stack. The plan returned exit code 2 with three additions, zero changes and zero deletions.

Inspection of the saved plan JSON verified one security group and two Microsoft Sentinel Reader grants. Each grant references the new group's object ID. The scopes are the Security Log Analytics workspace and its SecurityInsights solution. The embedded configuration explicitly sets `members = []`. AzureAD 3.10.0 leaves the computed membership value unknown until apply, and no separate membership action is present in the plan.

The binary is local and Git-ignored. SHA-256 is `1a4fd400034a0f24acee87f12abb9df4e406bf296036e9bf7564814a8a433f0e`. The owner subsequently authorized deployment of this exact plan.

## Deployed reader group verification

On 2026-12-26 at 14:05 UTC, Entra readback found one `sg-azure-soc-sentinel-readers` security group with mail disabled and zero direct members. This was the baseline before the separate pilot membership deployment.

Azure role assignment readback confirmed exactly two direct grants to the new group in the Security subscription. Both have principal type Group and the Microsoft Sentinel Reader role.

| Scope | Matching grants |
| --- | --- |
| Log Analytics workspace `law-alz-security-weu` | 1 |
| SecurityInsights solution for `law-alz-security-weu` | 1 |

The approved apply recorded three additions. The repeat plan returned exit code 0. See the [apply evidence](../T-14-terraform-apply/README.md#soc-reader-rollout) and [repeat-plan evidence](../T-15-terraform-idempotency/README.md#soc-reader-rollout). User-level positive and negative tests remain pending under T-10.

## Saved pilot membership plan

On 2026-12-26 at 14:09 UTC, the configured Project 02 pilot was verified as an enabled Member in the lab tenant. Entra readback confirmed the existing reader group had zero members. Formatting and validation passed.

Terraform acquired and released the Phase 01 state lock and saved `soc-sentinel-pilot-membership.tfplan` in the monitoring stack. The plan returned exit code 2 with zero additions, one in-place update and zero deletions. Inspection of the saved plan JSON confirmed that the existing `azuread_group.soc_sentinel_readers` changes only its members attribute, from an empty list to the single approved pilot. Both existing Microsoft Sentinel Reader grants remain unchanged.

The binary is local and Git-ignored. SHA-256 is `4780fba89b6c7331e9d6d53f941da3da504c9cc89d31ed3e1928bf96c259adc4`. The owner subsequently authorized deployment of this exact plan.

## Pilot membership verification

On 2026-12-26 at 14:10 UTC, Entra readback returned exactly one direct member for `sg-azure-soc-sentinel-readers`. Its object ID matched the locally configured pilot ID and a separate directory lookup confirmed the account as the enabled **ZT Pilot Employee 01** Member. The role assignment resources refreshed without changes in the repeat plan, which returned exit code 0. See the [apply](../T-14-terraform-apply/README.md#pilot-membership) and [idempotency](../T-15-terraform-idempotency/README.md#pilot-membership) evidence. The [pilot effective-access evidence](../T-10-least-privilege/README.md#reviewed-evidence) is recorded in T-10.

## Portal screenshots

The reviewed screenshots show one direct member and both resource-scoped role assignments. The role assignment screenshots show the group, the Microsoft Sentinel Reader role and the This resource scope. The SecurityInsights solution is a separate Azure resource associated with the workspace, so the two screenshots show different assignment scopes.

| File | View and evidence |
| --- | --- |
| 01-pilot-group-membership.png | Microsoft Entra admin center, Entra ID > Groups > All groups > `sg-azure-soc-sentinel-readers` > Members. Show the group name and the single ZT Pilot Employee 01 row. |
| 02-sentinel-reader-workspace-rbac.png | Azure portal, `law-alz-security-weu` > Access control (IAM) > Role assignments. Filter to the SOC group and show Microsoft Sentinel Reader with scope This resource. |
| 03-sentinel-reader-solution-rbac.png | Azure portal, resource group `rg-alz-security-weu` > `SecurityInsights(law-alz-security-weu)` > Access control (IAM) > Role assignments. Filter to the same group and show Microsoft Sentinel Reader with scope This resource. |

Mask user principal names, email addresses, tenant, subscription and object IDs, and unrelated assignments before saving evidence. Keep the synthetic pilot display name, group name, role and scope visible. See the [Azure role assignment views](https://learn.microsoft.com/en-us/azure/role-based-access-control/role-assignments-list-portal).

## Responder rollout preparation

The Terraform configuration defines an empty `sg-azure-soc-sentinel-responders` Entra security group and two Microsoft Sentinel Responder assignments at the Security workspace and its SecurityInsights solution. The live directory returned no group with that display name. The built-in role definition includes incident and automation-rule operations. Formatting and validation passed.

On 2026-12-27 at 12:00 UTC, the plan stopped before producing an action summary because the Azure Storage backend returned HTTP 403 with AuthorizationFailure. The signed-in operator still held Storage Blob Data Contributor at the state container. The state storage account uses a default-deny network rule set with two IP rules, zero virtual network rules and no trusted service bypass. The backend data-plane metadata check was also denied. The storage configuration was left unchanged. The saved plan and rollout are recorded below.

## Saved responder rollout plan

On 2026-12-27 at 12:04 UTC, the owner approved adding the operator's current public IPv4 as a single-address Allow rule to the Terraform-state storage firewall. Readback verified that its IP rules increased from two to three and preserved the two existing rules, deny-by-default, no trusted service bypass and shared key settings. The Phase 01 blob was readable again through Entra authentication. The IP address is omitted from this evidence. The Landing Zone bootstrap continues to own the storage account. Its Terraform allowlist was not edited and a later bootstrap apply may reconcile the additive rule.

At 12:05 UTC Terraform locked the remote state, saved `soc-sentinel-responders.tfplan` and released the lock. The detailed exit code was 2, with three additions, zero changes and zero deletions. The saved plan JSON verified one assigned Entra security group with explicit empty membership and two Microsoft Sentinel Responder assignments referencing that group, one scoped to the Security workspace and one to its SecurityInsights solution. Existing resources, including the Reader configuration, have no planned changes.

The binary is local and Git-ignored. SHA-256 is `778254557caa02d2ec40d59a531f170513d74564e8c207f1c18bc9f8dd2728af`. The operator later reported applying the plan. See the [apply record](../T-14-terraform-apply/README.md#soc-responder-rollout).

## Deployed responder group verification

On 2026-12-27 at 16:18 UTC, Entra returned one `sg-azure-soc-sentinel-responders` security group with mail disabled and zero direct members. The Azure role assignment readback matched exactly two grants to the group in the Security subscription.

| Scope | Role | Matching grants |
| --- | --- | --- |
| Log Analytics workspace `law-alz-security-weu` | Microsoft Sentinel Responder | 1 |
| SecurityInsights solution for `law-alz-security-weu` | Microsoft Sentinel Responder | 1 |

The remotely stored Terraform addresses matched the three deployed resources, and the [repeat plan](../T-15-terraform-idempotency/README.md#soc-responder-rollout) returned exit code 0. The separate pilot membership rollout is recorded below. User-level Responder validation remains pending.

## Saved Responder pilot membership plan

On 2026-12-27 at 16:23 UTC, Entra readback confirmed the approved pilot was enabled and the existing Responder group had zero members. Formatting and validation passed. Terraform acquired and released the Phase 01 state lock and saved `soc-sentinel-responder-pilot-membership.tfplan`.

The detailed exit code was 2. Inspection of the saved plan JSON verified zero creations, one in-place update and zero deletions. The only managed change was the `members` attribute of `azuread_group.soc_sentinel_responders`, from an empty list to the single approved Zero Trust pilot. The Reader group membership and all four existing Azure role assignments have no planned changes.

The binary is local and Git-ignored. SHA-256 is `f0c0a9b93dc3bf4d0d78db9c60c5c15d1d87d95df61acd37ebdf70afdc10c0d5`. The owner subsequently authorized applying the plan. The pilot grant is intended for testing and requires a separately reviewed membership removal after the test.

## Responder pilot membership verification

On 2026-12-27 at 16:25 UTC, Entra readback confirmed the enabled **ZT Pilot Employee 01** account as the sole direct member of both the SOC Reader and SOC Responder groups. The [approved apply](../T-14-terraform-apply/README.md#responder-pilot-membership) changed only the Responder group. The [repeat plan](../T-15-terraform-idempotency/README.md#responder-pilot-membership) refreshed both groups and all four role assignments and returned exit code 0.

The Security workspace automation-rule inventory was empty during the same preflight. The [Responder access test](../T-10-least-privilege/responder-test.md) and verified membership cleanup are documented below.

## Saved Responder pilot removal plan

On 2026-12-27 at 16:48 UTC, after the [synthetic test incident was closed](../T-10-least-privilege/responder-test.md#4-change-only-the-synthetic-incident-from-new-to-active), Entra readback confirmed the approved pilot was still the sole member of the Responder group. Formatting and validation passed. Terraform acquired and released the Phase 01 state lock and saved `soc-sentinel-responder-pilot-removal.tfplan`.

The detailed exit code was 2. Inspection of the saved plan JSON verified zero creations, one in-place update and zero deletions. The only managed change was the `members` attribute of `azuread_group.soc_sentinel_responders`, from the single approved Zero Trust pilot to an empty list. The pilot's Reader membership and all four existing Azure role assignments have no planned changes.

The binary is local and Git-ignored. SHA-256 is `b645389c30a340228caf9ac2cf1babecc22fb3a34cc6789d9d40f3ec81a998fc`. The owner subsequently authorized applying the removal plan.

## Responder pilot removal verification

On 2026-12-27 at 16:50 UTC, Entra readback confirmed zero direct members in `sg-azure-soc-sentinel-responders`. The Reader group still had exactly one direct member, **ZT Pilot Employee 01**. The reviewed removal plan changed only the Responder group's members attribute. The [approved apply](../T-14-terraform-apply/README.md#responder-pilot-removal) updated one existing resource and the [repeat plan](../T-15-terraform-idempotency/README.md#responder-pilot-removal) refreshed both groups and all four role assignments and returned exit code 0.

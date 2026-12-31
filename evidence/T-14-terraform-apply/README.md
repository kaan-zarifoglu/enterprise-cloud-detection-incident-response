# T-14 | Approved Sentinel deployment

On 2026-12-26 at 13:42 UTC, the owner authorized applying the [reviewed saved plan](../T-13-terraform-plan/README.md). The SHA-256 hash matched the reviewed artifact before execution. Terraform acquired and released the Phase 01 remote state lock.

```text
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.
Apply exit code: 0
```

The apply finished at 13:43:00 UTC. The Phase 01 remote state contained one managed address, `azurerm_sentinel_log_analytics_workspace_onboarding.security`, plus the two existing data sources. The workspace output matched the existing Security workspace. See [ARM readback](../T-08-sentinel-onboarding/README.md) and [repeat-plan evidence](../T-15-terraform-idempotency/README.md).

## SOC reader rollout

On 2026-12-26 the owner authorized the reviewed `soc-sentinel-readers.tfplan`. The artifact hash matched [T-09](../T-09-soc-rbac/README.md#saved-reader-rollout-plan). Terraform applied the saved plan against the Phase 01 backend and released the state lock at completion.

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
Apply exit code: 0
```

The apply finished at 14:04:44 UTC. Remote state readback listed `azuread_group.soc_sentinel_readers`, `azurerm_role_assignment.soc_sentinel_readers` and `azurerm_role_assignment.soc_sentinel_readers_solution` alongside the existing Sentinel onboarding resource. See [T-09](../T-09-soc-rbac/README.md#deployed-reader-group-verification) for independent group and role readback.

## Pilot membership

On 2026-12-26 the owner authorized the reviewed `soc-sentinel-pilot-membership.tfplan`. The artifact hash matched [T-09](../T-09-soc-rbac/README.md#saved-pilot-membership-plan). Terraform applied the saved plan against the Phase 01 backend and released the state lock at completion.

```text
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
Apply exit code: 0
```

The apply finished at 14:10:26 UTC. The only modified resource was the existing SOC reader group. [Entra readback](../T-09-soc-rbac/README.md#pilot-membership-verification) confirmed exactly one direct member, the approved Zero Trust pilot.

## SOC responder rollout

The operator reported a successful apply after review of the [saved Responder plan](../T-09-soc-rbac/README.md#saved-responder-rollout-plan).

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

Independent readback on 2026-12-27 at 16:18 UTC confirmed the empty responder group and the two scoped grants in [T-09](../T-09-soc-rbac/README.md#deployed-responder-group-verification). The Phase 01 remote state included `azuread_group.soc_sentinel_responders`, `azurerm_role_assignment.soc_sentinel_responders` and `azurerm_role_assignment.soc_sentinel_responders_solution`.

## Responder pilot membership

On 2026-12-27 the owner authorized the reviewed `soc-sentinel-responder-pilot-membership.tfplan`. The artifact hash matched [T-09](../T-09-soc-rbac/README.md#saved-responder-pilot-membership-plan). Terraform applied the saved plan against the Phase 01 backend and released the state lock at completion.

```text
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
Apply exit code: 0
```

The apply finished at 16:24:43 UTC. The only modified resource was the existing SOC Responder group. [Entra readback](../T-09-soc-rbac/README.md#responder-pilot-membership-verification) confirmed exactly one direct member, the approved Zero Trust pilot.

## Responder pilot removal

On 2026-12-27 the owner authorized the reviewed `soc-sentinel-responder-pilot-removal.tfplan`. The artifact hash matched [T-09](../T-09-soc-rbac/README.md#saved-responder-pilot-removal-plan). Terraform applied the saved plan against the Phase 01 backend and released the state lock at completion.

```text
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
Apply exit code: 0
```

The apply finished at 16:50:15 UTC. The only modified resource was the existing SOC Responder group. [Entra readback](../T-09-soc-rbac/README.md#responder-pilot-removal-verification) confirmed the Responder group was empty and the pilot remained the sole Reader group member.

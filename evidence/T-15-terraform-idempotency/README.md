# T-15 | Terraform idempotency

At 13:43 UTC on 2026-12-26, the monitoring stack ran `terraform plan -input=false -detailed-exitcode -lock-timeout=30s -no-color` against its operational backend after the approved apply. The plan refreshed the Sentinel onboarding state and resolved the existing workspace.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

The plan released the remote state lock and finished at 13:43:31 UTC.

## SOC reader rollout

On 2026-12-26 the same detailed-exit-code plan ran after the approved SOC reader apply. It refreshed the empty Entra group, both Azure role assignments and the existing Sentinel onboarding resource from the operational backend.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

Terraform released the state lock and finished at 14:05:13 UTC.

## Pilot membership

After the approved pilot membership apply, Terraform refreshed the group, the two Azure role assignments and the Sentinel onboarding state against the operational backend.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

Terraform released the state lock and finished at 14:11:04 UTC on 2026-12-26. If a supplemental terminal screenshot is captured, save it here as `01-pilot-membership-idempotency.png` with the no-change result and exit code visible. Mask any resource identifiers.

## SOC responder rollout

After the operator reported applying the Responder rollout, Terraform ran the detailed-exit-code plan against the Phase 01 backend. It refreshed the Responder group and both role assignments along with the Reader and onboarding resources.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

Terraform released the state lock and finished at 16:18:16 UTC on 2026-12-27.

## Responder pilot membership

After the approved Responder pilot membership apply, Terraform refreshed both groups, all four scoped Azure role assignments and Sentinel onboarding against the operational backend.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

Terraform released the state lock and finished at 16:25:33 UTC on 2026-12-27.

## Responder pilot removal

After the approved Responder pilot membership removal, Terraform refreshed both groups, all four scoped Azure role assignments and Sentinel onboarding against the operational backend.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

Terraform released the state lock and finished at 16:50:45 UTC on 2026-12-27.

## Phase 01 closeout

On 2026-12-27 at 17:05 UTC, `terraform fmt -check -no-color`, `terraform validate -no-color` and the repository foundation check passed. Blob metadata readback confirmed separate Bootstrap and Phase 01 state keys in `tfstate-detection`. The operational state was readable and contained the Sentinel onboarding state, two SOC groups and four scoped role assignments, plus four data-source entries.

The final plan used `terraform plan -input=false -detailed-exitcode -lock=false -no-color`. It read the existing Azure resources and state without acquiring a blob lease. AzureRM automatic provider registration remained disabled.

```text
No changes. Your infrastructure matches the configuration.
Plan exit code: 0
```

The plan finished at 17:06:11 UTC. A separate ARM readback returned `onboardingStates/default`, an empty Sentinel connector list, the West Europe workspace with 30-day default retention and no daily cap, and local authentication disabled. The closeout used read operations only.

# Phase 03 | Detection engineering stack

The stack targets the existing Sentinel workspace `law-alz-security-weu` in the Security subscription. Phase 01 owns Sentinel onboarding. Phase 02 owns the source access assignments and the Key Vault audit route. Project 01 owns the Landing Zone workspaces and Activity Log routes.

## Local configuration

Copy `backend.hcl.example` and `terraform.tfvars.example` to their corresponding ignored local files. Use the existing bootstrap storage account for `backend.hcl` and the **Security** subscription ID for the AzureRM provider. The backend uses Entra authentication independently of the workload provider.

| Backend setting | Value |
| --- | --- |
| Container | `tfstate-detection` |
| Blob key | `03-detection-engineering/terraform.tfstate` |

After approval to initialize remote state, run `terraform init -backend-config=backend.hcl -input=false` from this directory. Verify access to the exact Phase 03 state key. Run `terraform fmt -check` and `terraform validate` locally. Before deployment, review the saved plan for intended rule resources and their enabled state.

## Activity Log route review

The [Terraform resource](activity_route.tf) manages `diag-cdir-security-activity-administrative` at subscription scope in `sub-platform-security`. It sends only the `Administrative` category to `law-alz-security-weu`. It copies the full category for that subscription. The existing diagnostic setting to Management remains outside this configuration. [Azure Activity Log export](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/activity-log#export-activity-log)

On 2026-12-28 at 20:34 UTC, a Terraform plan against live Azure metadata returned **1 add, 0 change, 0 destroy**. The single managed action creates the proposed subscription diagnostic setting. Azure readback before and after the plan confirmed that the Management route and its eight enabled categories were unchanged and the temporary Project 01 rule was absent. The Security workspace's `AzureActivity` table reported the Analytics plan.

The first review used a temporary local-backend copy because the Phase 03 state blob was absent. The initial local preview is saved at `.terraform/phase03-activity-administrative.tfplan`.

The final review at 20:36 UTC used the real Entra-authenticated AzureRM backend, container `tfstate-detection` and key `03-detection-engineering/terraform.tfstate`. Initialization created the empty state blob. The plan left the state unchanged and confirmed **1 add, 0 change, 0 destroy** with the correct subscription, workspace and category. Azure readback confirmed unchanged Management routing and an absent temporary Project 01 rule. The ignored final plan is `.terraform/phase03-activity-administrative-remote.tfplan`.

The approved saved plan was applied at 20:38 UTC. Terraform reported **1 added, 0 changed, 0 destroyed**. The reviewed resource was activated in the stack so subsequent plans retain the new route. Azure confirmed the new destination and category, the unchanged Management route, and the absence of the temporary Project 01 rule. Phase 03 state contains one managed resource. The post-apply check against the remote backend reported no changes. Verify a new lab Role Assignment event in Security before switching the scheduled detection's Activity source.

### Post-deployment delivery check

The Azure subscription Activity Log showed the diagnostic setting write and an Administrative action from each of two empty-template ARM What-If probes. The probes did not deploy or change resources. For activity from `sub-platform-security` since the apply started at 20:38:24 UTC, the last cross-workspace check at 21:01:18 UTC returned **6 Administrative records in Management and 0 in Security**. A separate local Security query at 20:54 UTC also returned zero `AzureActivity` rows in its 24-hour window. The route and all eight Management categories were still present at 21:00 UTC, with the temporary Project 01 rule absent. Delivery to Security remains unverified. Azure documents up to 90 minutes for data to start flowing after a new diagnostic setting. [Azure Monitor startup latency](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/diagnostic-settings#expected-latency-after-creating-a-diagnostic-setting)

The follow-up at 21:02:46 UTC confirmed delivery. Security returned **two Administrative `Microsoft.Resources/deployments/whatIf/action` records** and Management returned six Administrative records in the same window. Both Security event IDs matched Management. The first matching Security record was generated at 20:51:33.744 UTC and ingested at 21:00:59.614 UTC, about 9 minutes 26 seconds later. The same check returned zero role-assignment write records in Security. The route acceptance covers Administrative delivery. Lab role-assignment validation and scheduled Sentinel rule execution remain open.

## KQL integration

Keep the query in the repository's [detections directory](../../../detections/README.md). Use `file()` for a rule with no environment substitutions and `templatefile()` when a reviewed rule requires deployment-specific identifiers. Keep workspace references literal in the rendered KQL. Add a map keyed by stable rule IDs and use `for_each` once multiple deployable rules share a configuration shape. Keep standalone signals out of the rule map until a use case warrants a rule.

See the [readiness assessment](../../../docs/phase-03.md) for rule eligibility and provider schema verification.

## T-05 scheduled rule review

The [Terraform resource](t05_scheduled_rule.tf) manages a disabled Scheduled rule in `law-alz-security-weu`. Its configured frequency is five minutes with a 70-minute query period. The rendered query uses a non-overlapping five-minute read slice with a 20-minute readiness buffer, then reads 40 preceding minutes for the sign-in and grant request. The event chain still requires chronological ordering within 30 minutes. Actual Sentinel scheduling and events arriving later than the buffer require runtime validation. [Scheduled analytics rules](https://learn.microsoft.com/en-us/azure/sentinel/scheduled-rules-overview)

Render the candidate from the repository root with the approved [T-05 inputs](../../../tests/detections/t-05-identity-to-secret.md#render-the-query). Store the output locally under `.terraform` in this stack. The current review query uses `cdir-t21-probe` from the historical lab test. Choose the exact approved dummy secret for the future activation plan. Keep rendered KQL and saved plans out of Git.

```powershell
& ./detections/correlation/Render-T05.ps1 @t05Inputs -Scheduled |
    Set-Content -LiteralPath 'terraform/stacks/03-detection-engineering/.terraform/t05-scheduled.kql' -Encoding utf8 -NoNewline
```

On 2026-12-29, `terraform validate` and the isolated AzureRM 5.0.0 mock plan passed for the disabled rule, schedule, query, alert grouping, incident setting and entity mappings. The initial remote review stopped before planning when Azure Storage returned HTTP 403 `AuthorizationFailure` for the established Phase 03 state key. The Storage CLI also reported possible network-rule blocking.

The backend diagnosis at 09:58 UTC confirmed that the configured account and key match the Detection bootstrap, Entra authentication is active, and the current operator has a direct `Storage Blob Data Contributor` grant on the Detection container. The storage account allows its public endpoint only from selected networks. It has four IP rules, zero VNet rules and zero approved private endpoints. This workstation resolved the blob endpoint to a public address, and the authenticated exact-blob read still failed. There were no existing workspace destinations for Blob `StorageRead` diagnostics to identify the rejected source IP. The findings point to the storage network path. Resume the review from an approved network and repeat the exact state-blob read before planning. No backend setting, network rule or role grant was changed. [Azure Blob 403 diagnosis](https://learn.microsoft.com/en-us/troubleshoot/azure/azure-storage/blobs/authentication/storage-troubleshoot-403-errors)

The first recheck after the reported network switch still failed. Terraform returned HTTP 403 `AuthorizationFailure` at 10:00:55 UTC, and the exact-blob check still reported a network rules hint at 10:01:46 UTC. The live precheck confirmed both Activity routes and that the Project 01 temporary rule was absent.

### Final Phase 03 remote plan

The Entra-authenticated state blob was readable on a follow-up check. The final plan at **10:05:24 UTC on 2026-12-29** used the existing Phase 03 remote backend and returned **1 add, 0 change, 0 destroy**. The only planned action creates `azurerm_sentinel_alert_rule_scheduled.t05_identity_to_secret` in `law-alz-security-weu` with `enabled = false`, a five-minute frequency and a 70-minute query period. The saved plan contains the tested Security-local Activity query, Account and AzureResource mappings, an alert per result and incident creation configured for subsequent activation.

The state blob version, state lineage and state serial matched before and after the plan. The existing managed Activity route was a no-op. Azure readback confirmed both Activity routes were unchanged, the candidate rule was absent and the temporary Project 01 rule was absent. The saved plan is ignored at `.terraform/phase03-t05-scheduled-remote.tfplan`. The resource example was loaded in an isolated copy for the plan. No apply was performed.

### Disabled rule deployment

The approved saved plan was applied at **10:08:42 UTC on 2026-12-29**. Terraform reported **1 added, 0 changed, 0 destroyed**. The rule declaration is now active in the stack configuration with `enabled = false`. Azure ARM confirmed that the rule exists in `law-alz-security-weu`, is of kind `Scheduled`, and has `enabled = false`. Its query and schedule matched the saved plan. Both Activity routes matched their pre-apply settings, and the temporary Project 01 rule was absent. The Phase 03 state contains the existing Activity route and the new disabled rule. The post-apply plan returned no changes. Scheduled execution, alert creation and incident creation remain open.

The [runtime verification plan](../../../tests/detections/t-05-sentinel-runtime.md) records the verified Sentinel health scope and the separate remote plan for diagnostic settings.

# T-13 | Terraform preparation plan

On 2026-12-26, Terraform 1.14.5 and the locked AzureRM 5.0.0 provider validated a temporary copy of the root with a local backend. The live plan read `data.azurerm_client_config.current` and `data.azurerm_resources.security_workspace` successfully. The sole diff was the new `security_workspace_id` output. `terraform plan -detailed-exitcode` returned 2, which represents that output diff. There were zero managed resource actions. No plan file was saved.

Entra-authenticated Azure Storage metadata confirmed the existing Bootstrap blob and the absence of the Phase 01 blob. These observations preceded approved operational backend initialization. At 13:34 UTC, after owner approval, `terraform init` configured the AzureRM backend using Entra authentication and the locked AzureRM 5.0.0 provider. Storage metadata confirmed the new `tfstate-detection/01-monitoring-foundation/terraform.tfstate` blob. `terraform state pull` read back zero managed resources and zero outputs. Terraform validation passed.

The first plan against this backend returned exit code 2 with **1 to add, 0 to change, 0 to destroy**. The only managed action was creation of `azurerm_sentinel_log_analytics_workspace_onboarding.security` for `law-alz-security-weu` with customer-managed keys disabled for Sentinel. The output shows the existing workspace ARM ID. The plan was a preview and did not save an artifact. `Microsoft.SecurityInsights` was still NotRegistered and no apply was run.


## Saved plan review

On 2026-12-26 at 13:40 UTC, `Microsoft.SecurityInsights` was verified Registered in the Security subscription after owner-approved registration. The subsequent ARM read of `onboardingStates/default` confirmed Sentinel remained absent. `terraform fmt -check` and `terraform validate` passed.

Terraform acquired and released the Phase 01 state lock and saved `sentinel-onboarding.tfplan` in the monitoring stack. The plan returned exit code 2 with **1 to add, 0 to change, 0 to destroy**. Inspection of the saved binary using `terraform show -json` confirmed the sole managed action was creation of `azurerm_sentinel_log_analytics_workspace_onboarding.security` for `law-alz-security-weu`, with customer-managed keys disabled for Sentinel. The output resolves to the same workspace ARM ID.

The binary is local and Git-ignored. SHA-256 is `8745e9fb2f3c92616413aa346166a48b128df37cebb193f52f9ef885155c8a7a`. The owner subsequently approved deployment. See the [apply evidence](../T-14-terraform-apply/README.md).

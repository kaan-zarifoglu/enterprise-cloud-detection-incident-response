# T-18 | Lab Key Vault deployment

On 2026-12-27 the owner approved Microsoft.KeyVault registration in the Security subscription and the Lab Key Vault deployment. The following observations omit Azure identifiers and sensitive outputs.

| Check | Observed result |
|---|---|
| Provider registration | Microsoft.KeyVault reported Registered in Security. |
| Formatting and validation | terraform fmt -check and terraform validate passed. |
| Saved plan | One creation, zero updates and zero deletions. The only managed change was azurerm_key_vault.lab using the verified Security provider configuration. |
| Apply | One resource added, zero changed and zero destroyed. |
| Remote state | terraform state list included azurerm_key_vault.lab. |
| Azure readback | Provisioning succeeded in West Europe. RBAC authorization was enabled, public network access was disabled and soft-delete retention was seven days. |
| Post-apply plan | No changes. Terraform detailed exit code 0. |

This check covers deployment and configuration convergence. Audit ingestion, data-plane connectivity and test identities remain part of Phase 02F.

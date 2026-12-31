# Log onboarding

Management is the default subscription. The Security provider alias reads the existing Sentinel workspace and resource group. Both workspace lookups use ARM metadata without retrieving shared keys. See the [source inventory](../../../evidence/T-16-log-source-inventory/README.md) and [routing decision](../../../docs/decisions/0003-log-routing.md).

## Remote state

Keep backend.hcl and terraform.tfvars local. Supply the existing state account, shared tenant, Management subscription_id and Security security_subscription_id. The backend uses Microsoft Entra authentication for container tfstate-detection and key 02-log-onboarding/terraform.tfstate.

~~~powershell
terraform init -reconfigure -input=false -lockfile=readonly '-backend-config=backend.hcl'
terraform fmt -check
terraform validate
terraform state list
~~~

On 2026-12-27 backend initialization and remote state access succeeded. The state listed zero resource addresses. A read-only baseline plan resolved both workspaces and proposed the sensitive workspace_ids output. The subsequent approved vault deployment persisted the resource and output in remote state. Keep raw Terraform logs and plan files local.

## Lab Key Vault

Phase 02A found no existing vault in the four scoped subscriptions. The lab vault uses the Security provider alias and the existing Security resource group data source. The alias disables automatic vault purge on destroy and automatic recovery on creation.

The owner approved Microsoft.KeyVault registration in Security and vault deployment on 2026-12-27. The provider was registered explicitly and automatic provider registration remains disabled. The post-apply plan returned no changes. [T-21](../../../evidence/T-21-key-vault-audit-logging/README.md) records the network path, audit route and lab identity tests. See [T-18](../../../evidence/T-18-lab-vault-deployment/README.md) for the deployment.

## SOC Activity Log access

The existing Management AzureActivity grant for the SOC Readers group is managed in soc_activity_rbac.tf. The role definition and conditional assignment were imported into this stack on 2026-12-27. The post-import plan reported no changes. The pilot access tests remain tracked in [T-20](../../../evidence/T-20-azure-activity-access/README.md).

## SOC Entra log access

Set `entra_workspace_resource_id` in the ignored `terraform.tfvars` to the full ARM ID of the existing Entra source workspace documented as Other in T-19. The `entra` provider alias uses that workspace's subscription and disables automatic resource provider registration. The assignment in `soc_entra_rbac.tf` uses the built-in Log Analytics Data Reader role and an ABAC condition that permits only SigninLogs and AuditLogs for table data reads. The assignment scope is the existing Entra workspace and the principal is the existing SOC Readers group. See [T-01](../../../evidence/T-01-source-health/README.md) and [Azure Monitor granular RBAC](https://learn.microsoft.com/azure/azure-monitor/logs/granular-rbac-log-analytics).

Formatting, validation and the live plan passed. The owner approved apply of the regenerated saved plan on 2026-12-28. Apply added one assignment with zero other changes. ARM confirmed the two-table condition and the post-apply plan returned no changes. The effective pilot retest covers both allowed tables and a populated out-of-scope table.

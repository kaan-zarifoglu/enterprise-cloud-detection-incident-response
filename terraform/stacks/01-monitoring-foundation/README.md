# Monitoring foundation

This root uses AzureRM 5.0.0 and AzureAD 3.10.0 and references the Landing Zone workspace selected by [ADR 0001](../../../docs/decisions/0001-workspace.md). The AzureRM provider targets the security subscription. The Entra-authenticated backend uses the existing storage account from 00-bootstrap and a separate blob at `tfstate-detection/01-monitoring-foundation/terraform.tfstate`.

The workspace lookup uses ARM inventory metadata. It checks the provider context, requires exactly one match, and validates West Europe. The dedicated Log Analytics data source exposes shared-key fields. The generic lookup needs only the ARM ID for Sentinel and workspace-scoped RBAC.

## Local setup

Copy `backend.hcl.example` and `terraform.tfvars.example` to their corresponding ignored paths if local files are absent. Use the same state storage account as 00-bootstrap and the security subscription ID in `terraform.tfvars`. Authenticate with the approved tenant using Azure CLI. The backend operator needs Storage Blob Data Contributor at the state container. Keep plan files, state and full provider output private. See the [HashiCorp backend documentation](https://developer.hashicorp.com/terraform/language/backend/azurerm).

## Validation and deployment gates

1. Check the target blob using Entra-authenticated storage readback. With owner approval to initialize an absent blob, run `terraform init -input=false -lockfile=readonly -backend-config=backend.hcl`. Terraform 1.14.5 can create an empty state blob during initialization.
2. Run `terraform fmt -check -diff` and `terraform validate`. Check the workspace ARM ID privately against the expected subscription, resource group and name.
3. Recheck Sentinel onboarding and the owner of any existing onboarding state. Confirm workspace CMK requirements, the budget and required provider registration. Provider auto-registration is disabled. See the [phase assessment and rollout](../../../docs/phase-01.md).
4. Review a saved plan privately. For initial enablement, expect one onboarding creation and zero updates or deletes. If onboarding already exists, pause and reconcile ownership before planning an import.
5. Apply only the reviewed plan after explicit deployment approval. Verify the onboarding state and Defender portal workspace connection. Run `terraform plan -input=false -detailed-exitcode` and record exit 0 as the post-deployment idempotency check.

## SOC role assignment preparation

The directory provider uses the configured lab tenant. Review group ownership, membership, the workspace scope and the role definition before applying any group or role assignment. Start with the dedicated reader group and its assignments on the workspace and the associated SecurityInsights solution. See the [Phase 01D lab sequence](../../../docs/phase-01.md#phase-01d-lab-sequence).

The reader group manages its membership through its members argument. For the approved Project 02 pilot, set the verified Entra object ID in the Git-ignored terraform.tfvars as soc_pilot_user_object_id and reference it as the sole member. Review an in-place group update with one member added and no role assignment actions before requesting deployment approval.

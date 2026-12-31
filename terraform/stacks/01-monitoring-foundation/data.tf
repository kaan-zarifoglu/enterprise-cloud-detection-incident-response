data "azuread_client_config" "current" {}

data "azurerm_client_config" "current" {}

# Read ARM inventory metadata without requesting the workspace shared keys.
data "azurerm_resources" "security_workspace" {
  name                = var.workspace_name
  resource_group_name = var.workspace_resource_group_name
  type                = "Microsoft.OperationalInsights/workspaces"

  lifecycle {
    precondition {
      condition = (
        lower(data.azurerm_client_config.current.tenant_id) == lower(var.tenant_id) &&
        lower(data.azurerm_client_config.current.subscription_id) == lower(var.subscription_id)
      )
      error_message = "The AzureRM context must match the configured lab tenant and security subscription."
    }

    postcondition {
      condition     = length(self.resources) == 1
      error_message = "Exactly one Log Analytics workspace must match the configured name and resource group in the security subscription."
    }

    postcondition {
      condition     = alltrue([for workspace in self.resources : workspace.location == local.expected_workspace_location])
      error_message = "ADR 0001 requires the existing workspace in West Europe."
    }
  }
}

# Read the Sentinel solution independently so SOC access can use its exact scope.
data "azurerm_resources" "sentinel_solution" {
  name                = "SecurityInsights(${var.workspace_name})"
  resource_group_name = var.workspace_resource_group_name
  type                = "Microsoft.OperationsManagement/solutions"

  depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.security]

  lifecycle {
    postcondition {
      condition     = length(self.resources) == 1
      error_message = "Exactly one SecurityInsights solution must match the selected Sentinel workspace."
    }
  }
}

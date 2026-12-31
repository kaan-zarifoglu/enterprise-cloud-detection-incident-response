data "azurerm_client_config" "current" {}

# Resolve ARM metadata without retrieving workspace shared keys.
data "azurerm_resources" "security_workspace" {
  name                = "law-alz-security-weu"
  resource_group_name = "rg-alz-security-weu"
  type                = "Microsoft.OperationalInsights/workspaces"

  lifecycle {
    precondition {
      condition = (
        lower(data.azurerm_client_config.current.tenant_id) == lower(var.tenant_id) &&
        lower(data.azurerm_client_config.current.subscription_id) == lower(var.security_subscription_id)
      )
      error_message = "The AzureRM context must match the configured lab tenant and Security subscription."
    }

    postcondition {
      condition     = length(self.resources) == 1 && alltrue([for workspace in self.resources : workspace.location == "westeurope"])
      error_message = "Expected exactly one existing Security workspace in West Europe."
    }
  }
}

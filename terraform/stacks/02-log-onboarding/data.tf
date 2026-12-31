data "azurerm_resources" "management" {
  type                = "Microsoft.OperationalInsights/workspaces"
  name                = "law-alz-management-weu"
  resource_group_name = "rg-alz-management-weu"

  lifecycle {
    precondition {
      condition     = lower(var.subscription_id) != lower(var.security_subscription_id)
      error_message = "Management and Security must use distinct subscriptions."
    }
    postcondition {
      condition     = length(self.resources) == 1 && alltrue([for w in self.resources : w.location == "westeurope"])
      error_message = "Expected exactly one existing management workspace in West Europe."
    }
  }
}

data "azurerm_resources" "security" {
  provider            = azurerm.security
  type                = "Microsoft.OperationalInsights/workspaces"
  name                = "law-alz-security-weu"
  resource_group_name = "rg-alz-security-weu"

  lifecycle {
    precondition {
      condition     = lower(var.subscription_id) != lower(var.security_subscription_id)
      error_message = "Management and Security must use distinct subscriptions."
    }
    postcondition {
      condition     = length(self.resources) == 1 && alltrue([for w in self.resources : w.location == "westeurope"])
      error_message = "Expected exactly one existing security workspace in West Europe."
    }
  }
}

data "azurerm_resource_group" "security" {
  provider = azurerm.security
  name     = "rg-alz-security-weu"
}

data "azurerm_resource_group" "management" {
  name = "rg-alz-management-weu"
}

data "azurerm_virtual_network" "corp" {
  provider            = azurerm.corp
  name                = "vnet-alz-corp-prod-weu"
  resource_group_name = "rg-alz-corp-prod-weu"
}

data "azurerm_subnet" "corp_workload" {
  provider             = azurerm.corp
  name                 = "snet-workload"
  resource_group_name  = data.azurerm_virtual_network.corp.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.corp.name
}

data "azurerm_subnet" "corp_private_endpoints" {
  provider             = azurerm.corp
  name                 = "snet-private-endpoints"
  resource_group_name  = data.azurerm_virtual_network.corp.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.corp.name
}

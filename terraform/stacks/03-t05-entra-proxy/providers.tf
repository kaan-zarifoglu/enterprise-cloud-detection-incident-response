provider "azurerm" {
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.connectivity_subscription_id
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "corp"
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.corp_subscription_id
  resource_provider_registrations = "none"
}

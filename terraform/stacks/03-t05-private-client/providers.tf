provider "azurerm" {
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.corp_subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

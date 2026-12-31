provider "azurerm" {
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.security_subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

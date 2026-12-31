provider "azurerm" {
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "security"
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.security_subscription_id
  resource_provider_registrations = "none"
}

provider "azapi" {
  tenant_id                  = var.tenant_id
  subscription_id            = var.subscription_id
  skip_provider_registration = true
  enable_preflight           = false
}

provider "azapi" {
  alias                      = "security"
  tenant_id                  = var.tenant_id
  subscription_id            = var.security_subscription_id
  skip_provider_registration = true
  enable_preflight           = false
}

provider "azuread" {
  tenant_id = var.tenant_id
}

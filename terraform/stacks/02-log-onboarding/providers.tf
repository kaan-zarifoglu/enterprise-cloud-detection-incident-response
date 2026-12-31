provider "azurerm" {
  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}
provider "azurerm" {
  alias = "security"

  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = false
    }
  }

  tenant_id                       = var.tenant_id
  subscription_id                 = var.security_subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "corp"

  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = var.corp_subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "entra"

  features {}

  tenant_id                       = var.tenant_id
  subscription_id                 = local.entra_subscription_id
  resource_provider_registrations = "none"
}

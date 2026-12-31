resource "azurerm_key_vault" "lab" {
  provider                      = azurerm.security
  name                          = "kv-cdir-example-weu"
  resource_group_name           = data.azurerm_resource_group.security.name
  location                      = data.azurerm_resource_group.security.location
  tenant_id                     = var.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  public_network_access_enabled = false
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
}

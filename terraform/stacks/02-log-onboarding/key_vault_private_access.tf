resource "azurerm_private_dns_zone" "lab_vault" {
  provider = azurerm.corp

  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
}

resource "azurerm_private_dns_zone_virtual_network_link" "lab_vault_corp" {
  provider = azurerm.corp

  name                 = "link-corp-cdir-keyvault"
  private_dns_zone_id  = azurerm_private_dns_zone.lab_vault.id
  virtual_network_id   = data.azurerm_virtual_network.corp.id
  registration_enabled = false
}

resource "azurerm_private_endpoint" "lab_vault" {
  provider = azurerm.corp

  name                = "pe-cdir-kv-lab-weu"
  location            = data.azurerm_virtual_network.corp.location
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  subnet_id           = data.azurerm_subnet.corp_private_endpoints.id

  private_service_connection {
    name                           = "psc-cdir-kv-lab-weu"
    private_connection_resource_id = azurerm_key_vault.lab.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "key-vault"
    private_dns_zone_ids = [azurerm_private_dns_zone.lab_vault.id]
  }
}

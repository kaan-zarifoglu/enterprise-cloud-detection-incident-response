resource "azurerm_bastion_host" "client" {
  count = local.client_deployment_ready ? 1 : 0

  name                = "bas-cdir-t05-client-weu"
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  location            = data.azurerm_virtual_network.corp.location
  sku                 = "Developer"
  virtual_network_id  = data.azurerm_virtual_network.corp.id
}

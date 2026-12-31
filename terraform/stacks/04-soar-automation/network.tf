resource "azurerm_virtual_network" "management" {
  count = var.host == null ? 0 : 1

  name                = "vnet-cdir-soar-mgmt-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  address_space       = [var.host.vnet_address_space]
  tags                = local.tags
}

resource "azurerm_subnet" "soar" {
  count = var.host == null ? 0 : 1

  name                            = "snet-soar"
  resource_group_name             = azurerm_resource_group.soar.name
  virtual_network_name            = azurerm_virtual_network.management[0].name
  address_prefixes                = [cidrsubnet(var.host.vnet_address_space, 2, 0)]
  default_outbound_access_enabled = false
}

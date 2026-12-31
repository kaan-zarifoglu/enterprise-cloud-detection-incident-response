resource "azurerm_subnet" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                            = local.proxy_subnet_name
  resource_group_name             = data.azurerm_virtual_network.hub.resource_group_name
  virtual_network_name            = data.azurerm_virtual_network.hub.name
  address_prefixes                = [local.proxy_subnet_cidr]
  default_outbound_access_enabled = false

  lifecycle {
    precondition {
      condition     = trimspace(var.approval_reference) != ""
      error_message = "Record the approved Hub IPAM, NAT and client scope before enabling the proxy."
    }
  }
}

resource "azurerm_public_ip" "nat" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = "pip-cdir-t05-proxy-nat-weu"
  resource_group_name = data.azurerm_virtual_network.hub.resource_group_name
  location            = data.azurerm_virtual_network.hub.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = [local.proxy_zone]
}

resource "azurerm_nat_gateway" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = "nat-cdir-t05-proxy-weu"
  resource_group_name = data.azurerm_virtual_network.hub.resource_group_name
  location            = data.azurerm_virtual_network.hub.location
  sku_name            = "Standard"
  zones               = [local.proxy_zone]
}

resource "azurerm_nat_gateway_public_ip_association" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  nat_gateway_id       = azurerm_nat_gateway.proxy[count.index].id
  public_ip_address_id = azurerm_public_ip.nat[count.index].id
}

resource "azurerm_subnet_nat_gateway_association" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  subnet_id      = azurerm_subnet.proxy[count.index].id
  nat_gateway_id = azurerm_nat_gateway.proxy[count.index].id

  depends_on = [azurerm_nat_gateway_public_ip_association.proxy]
}

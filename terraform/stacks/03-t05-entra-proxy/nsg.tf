resource "azurerm_network_security_group" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = "nsg-cdir-t05-proxy-weu"
  resource_group_name = data.azurerm_virtual_network.hub.resource_group_name
  location            = data.azurerm_virtual_network.hub.location

  security_rule {
    name                       = "Allow-T05-Connect-Client"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(local.proxy_port)
    source_address_prefix      = local.t05_client_cidr
    destination_address_prefix = "${local.proxy_ipv4}/32"
  }

  security_rule {
    name                       = "Allow-Proxy-Public-Https"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "${local.proxy_ipv4}/32"
    destination_address_prefix = "Internet"
  }

  security_rule {
    name                       = "Deny-Other-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Deny-Other-Outbound"
    priority                   = 4096
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface_security_group_association" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  network_interface_id      = azurerm_network_interface.proxy[count.index].id
  network_security_group_id = azurerm_network_security_group.proxy[count.index].id
}

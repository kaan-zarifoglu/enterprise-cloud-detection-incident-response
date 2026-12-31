resource "azurerm_network_security_group" "client" {
  count = local.client_deployment_ready ? 1 : 0

  name                = "nsg-cdir-t05-client-weu"
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  location            = data.azurerm_virtual_network.corp.location

  security_rule {
    name                       = "Allow-Developer-Bastion-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = local.bastion_ssh_source_cidr
    destination_address_prefix = "${local.client_private_ip}/32"
  }

  security_rule {
    name                       = "Allow-Key-Vault-Private-Endpoint"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "${local.client_private_ip}/32"
    destination_address_prefix = "${local.vault_private_endpoint_ip}/32"
  }

  dynamic "security_rule" {
    for_each = length(local.egress_destination_prefixes) == 0 ? [] : [local.egress_destination_prefixes]

    content {
      name                         = "Allow-HTTPS-Proxy"
      priority                     = 120
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      destination_port_range       = tostring(local.https_proxy.port)
      source_address_prefix        = "${local.client_private_ip}/32"
      destination_address_prefixes = security_rule.value
    }
  }

  security_rule {
    name                       = "Deny-Other-Inbound"
    priority                   = 4095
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

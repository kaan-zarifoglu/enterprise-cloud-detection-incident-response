locals {
  network_access_enabled = var.host != null && var.network_access != null
  host_private_ip        = local.network_access_enabled ? cidrhost(cidrsubnet(var.host.vnet_address_space, 2, 0), 10) : null

  network_service_subnets = local.network_access_enabled ? {
    firewall            = { name = "AzureFirewallSubnet", index = 1 }
    firewall_management = { name = "AzureFirewallManagementSubnet", index = 2 }
    bastion             = { name = "AzureBastionSubnet", index = 3 }
  } : {}

  public_edge_ips = local.network_access_enabled ? toset(["bastion", "firewall", "firewall-management"]) : toset([])
}

resource "azurerm_subnet" "network_service" {
  for_each = local.network_service_subnets

  name                 = each.value.name
  resource_group_name  = azurerm_resource_group.soar.name
  virtual_network_name = azurerm_virtual_network.management[0].name
  address_prefixes     = [cidrsubnet(var.host.vnet_address_space, 2, each.value.index)]
}

resource "azurerm_public_ip" "network_edge" {
  for_each = local.public_edge_ips

  name                = "pip-cdir-soar-${each.key}-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_network_security_group" "workload" {
  count = local.network_access_enabled ? 1 : 0

  name                = "nsg-cdir-soar-workload-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  tags                = local.tags

  security_rule {
    name                       = "AllowBastionSsh"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = one(azurerm_subnet.network_service["bastion"].address_prefixes)
    destination_address_prefix = local.host_private_ip
  }

  security_rule {
    name                       = "AllowFirewallHttps"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = one(azurerm_subnet.network_service["firewall"].address_prefixes)
    destination_address_prefix = local.host_private_ip
  }

  security_rule {
    name                       = "DenyOtherInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowAzureDns"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "53"
    source_address_prefix      = local.host_private_ip
    destination_address_prefix = "AzurePlatformDNS"
  }

  # The UDR changes the next hop, so match the HTTPS destination here.
  # The Firewall policy restricts the actual destination hostnames.
  security_rule {
    name                       = "AllowRoutedHttps"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = local.host_private_ip
    destination_address_prefix = "Internet"
  }

  security_rule {
    name                       = "DenyOtherOutbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "workload" {
  count = local.network_access_enabled ? 1 : 0

  subnet_id                 = azurerm_subnet.soar[0].id
  network_security_group_id = azurerm_network_security_group.workload[0].id
}

resource "azurerm_route_table" "workload" {
  count = local.network_access_enabled ? 1 : 0

  name                          = "rt-cdir-soar-weu"
  resource_group_name           = azurerm_resource_group.soar.name
  location                      = azurerm_resource_group.soar.location
  bgp_route_propagation_enabled = false
  tags                          = local.tags

  route {
    name                   = "egress-via-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = one(azurerm_firewall.soar[0].ip_configuration).private_ip_address
  }
}

resource "azurerm_subnet_route_table_association" "workload" {
  count = local.network_access_enabled ? 1 : 0

  subnet_id      = azurerm_subnet.soar[0].id
  route_table_id = azurerm_route_table.workload[0].id
}

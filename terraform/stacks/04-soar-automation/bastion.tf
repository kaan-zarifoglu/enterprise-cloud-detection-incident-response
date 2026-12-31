locals {
  # Azure Bastion's platform flows stay on its dedicated subnet.
  bastion_platform_rules = {
    AllowGatewayManager  = { priority = 110, direction = "Inbound", source = "GatewayManager", destination = "*", ports = ["443"] }
    AllowLoadBalancer    = { priority = 120, direction = "Inbound", source = "AzureLoadBalancer", destination = "*", ports = ["443"] }
    AllowBastionInbound  = { priority = 130, direction = "Inbound", source = "VirtualNetwork", destination = "VirtualNetwork", ports = ["8080", "5701"] }
    AllowVmAccess        = { priority = 100, direction = "Outbound", source = "*", destination = "VirtualNetwork", ports = ["22", "3389"] }
    AllowAzureCloud      = { priority = 110, direction = "Outbound", source = "*", destination = "AzureCloud", ports = ["443"] }
    AllowBastionOutbound = { priority = 120, direction = "Outbound", source = "VirtualNetwork", destination = "VirtualNetwork", ports = ["8080", "5701"] }
    AllowCertificateHttp = { priority = 130, direction = "Outbound", source = "*", destination = "Internet", ports = ["80"] }
  }
}

resource "azurerm_network_security_group" "bastion" {
  count = local.network_access_enabled ? 1 : 0

  name                = "nsg-cdir-soar-bastion-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  tags                = local.tags

  security_rule {
    name                       = "AllowPortalHttps"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = one(var.network_access.bastion_operator_cidrs)
    destination_address_prefix = "*"
  }

  dynamic "security_rule" {
    for_each = local.bastion_platform_rules
    content {
      name                       = security_rule.key
      priority                   = security_rule.value.priority
      direction                  = security_rule.value.direction
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_ranges    = security_rule.value.ports
      source_address_prefix      = security_rule.value.source
      destination_address_prefix = security_rule.value.destination
    }
  }

  dynamic "security_rule" {
    for_each = toset(["Inbound", "Outbound"])
    content {
      name                       = "DenyOther${security_rule.value}"
      priority                   = 4000
      direction                  = security_rule.value
      access                     = "Deny"
      protocol                   = "*"
      source_port_range          = "*"
      destination_port_range     = "*"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "bastion" {
  count = local.network_access_enabled ? 1 : 0

  subnet_id                 = azurerm_subnet.network_service["bastion"].id
  network_security_group_id = azurerm_network_security_group.bastion[0].id
}

resource "azurerm_bastion_host" "soar" {
  count = local.network_access_enabled ? 1 : 0

  name                = "bas-cdir-soar-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  sku                 = "Basic"
  tags                = local.tags

  ip_configuration {
    name                 = "portal"
    subnet_id            = azurerm_subnet.network_service["bastion"].id
    public_ip_address_id = azurerm_public_ip.network_edge["bastion"].id
  }

  depends_on = [azurerm_subnet_network_security_group_association.bastion]
}

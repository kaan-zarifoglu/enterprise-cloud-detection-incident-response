resource "azurerm_ip_group" "logic_apps" {
  count = local.network_access_enabled ? 1 : 0

  name                = "ipg-cdir-soar-logicapps-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  cidrs               = var.network_access.logic_app_outbound_cidrs
  tags                = local.tags
}

resource "azurerm_firewall_policy" "soar" {
  count = local.network_access_enabled ? 1 : 0

  name                     = "afwp-cdir-soar-weu"
  resource_group_name      = azurerm_resource_group.soar.name
  location                 = azurerm_resource_group.soar.location
  sku                      = "Basic"
  threat_intelligence_mode = "Alert"
  tags                     = local.tags
}

resource "azurerm_firewall" "soar" {
  count = local.network_access_enabled ? 1 : 0

  name                = "afw-cdir-soar-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  sku_name            = "AZFW_VNet"
  sku_tier            = "Basic"
  firewall_policy_id  = azurerm_firewall_policy.soar[0].id
  tags                = local.tags

  ip_configuration {
    name                 = "data"
    subnet_id            = azurerm_subnet.network_service["firewall"].id
    public_ip_address_id = azurerm_public_ip.network_edge["firewall"].id
  }

  management_ip_configuration {
    name                 = "management"
    subnet_id            = azurerm_subnet.network_service["firewall_management"].id
    public_ip_address_id = azurerm_public_ip.network_edge["firewall-management"].id
  }
}

resource "azurerm_firewall_policy_rule_collection_group" "soar" {
  count = local.network_access_enabled ? 1 : 0

  name               = "rcg-cdir-soar"
  firewall_policy_id = azurerm_firewall_policy.soar[0].id
  priority           = 200

  nat_rule_collection {
    name     = "LogicAppsIngress"
    priority = 100
    action   = "Dnat"

    rule {
      name                = "NotificationsHttps"
      protocols           = ["TCP"]
      source_ip_groups    = [azurerm_ip_group.logic_apps[0].id]
      destination_address = azurerm_public_ip.network_edge["firewall"].ip_address
      destination_ports   = ["443"]
      translated_address  = local.host_private_ip
      translated_port     = "443"
    }
  }

  application_rule_collection {
    name     = "AdapterHttpsEgress"
    priority = 200
    action   = "Allow"

    rule {
      name              = "EntraSigningKeys"
      source_addresses  = [local.host_private_ip]
      destination_fqdns = ["login.microsoftonline.com"]

      protocols {
        type = "Https"
        port = 443
      }
    }

    dynamic "rule" {
      for_each = var.network_access.soc_gateway_fqdn == null ? [] : [var.network_access.soc_gateway_fqdn]
      content {
        name              = "ApprovedSocGateway"
        source_addresses  = [local.host_private_ip]
        destination_fqdns = [rule.value]

        protocols {
          type = "Https"
          port = 443
        }
      }
    }
  }
}

resource "azurerm_private_dns_zone" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = local.proxy_dns_zone
  resource_group_name = data.azurerm_virtual_network.hub.resource_group_name
}

resource "azurerm_private_dns_a_record" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = local.proxy_record_name
  private_dns_zone_id = azurerm_private_dns_zone.proxy[count.index].id
  ttl                 = 60
  records             = [local.proxy_ipv4]
}

resource "azurerm_private_dns_zone_virtual_network_link" "corp" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                 = "link-corp-cdir-t05-proxy"
  private_dns_zone_id  = azurerm_private_dns_zone.proxy[count.index].id
  virtual_network_id   = data.azurerm_virtual_network.corp.id
  registration_enabled = false
}

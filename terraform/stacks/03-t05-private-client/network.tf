resource "azurerm_network_interface_security_group_association" "client" {
  count = local.client_deployment_ready ? 1 : 0

  network_interface_id      = azurerm_network_interface.client[count.index].id
  network_security_group_id = azurerm_network_security_group.client[count.index].id
}

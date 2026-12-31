resource "azurerm_network_interface" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                = "nic-cdir-t05-proxy-weu"
  resource_group_name = data.azurerm_virtual_network.hub.resource_group_name
  location            = data.azurerm_virtual_network.hub.location

  ip_configuration {
    name                          = "proxy"
    subnet_id                     = azurerm_subnet.proxy[count.index].id
    private_ip_address_allocation = "Static"
    private_ip_address_version    = "IPv4"
    private_ip_address            = local.proxy_ipv4
  }
}

resource "azurerm_linux_virtual_machine" "proxy" {
  count = local.proxy_deployment_ready ? 1 : 0

  name                            = "vm-cdir-t05-proxy-weu"
  resource_group_name             = data.azurerm_virtual_network.hub.resource_group_name
  location                        = data.azurerm_virtual_network.hub.location
  size                            = "Standard_D2als_v6"
  zone                            = local.proxy_zone
  admin_username                  = "cdiradmin"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.proxy[count.index].id]
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    proxy_ipv4        = local.proxy_ipv4
    proxy_port        = local.proxy_port
    client_cidr       = local.t05_client_cidr
    allowed_hostnames = join(" ", local.allowed_https_fqdns)
  }))

  admin_ssh_key {
    username   = "cdiradmin"
    public_key = trimspace(var.proxy_ssh_public_key)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 32
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "22.04.202612120"
  }

  depends_on = [
    azurerm_network_interface_security_group_association.proxy,
    azurerm_subnet_nat_gateway_association.proxy,
  ]
}

resource "azurerm_network_interface" "client" {
  count = local.client_deployment_ready ? 1 : 0

  name                = "nic-cdir-t05-client-weu"
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  location            = data.azurerm_virtual_network.corp.location

  ip_configuration {
    name                          = "client"
    subnet_id                     = data.azurerm_subnet.corp_workload.id
    private_ip_address_allocation = "Static"
    private_ip_address_version    = "IPv4"
    private_ip_address            = local.client_private_ip
  }

  lifecycle {
    precondition {
      condition     = var.client_egress != null
      error_message = "Confirm the shared Workload NSG allowances and supply the network approval and proxy before enabling the T-05 client."
    }
  }
}

resource "azurerm_linux_virtual_machine" "client" {
  count = local.client_deployment_ready ? 1 : 0

  name                            = "vm-cdir-t05-client-weu"
  resource_group_name             = data.azurerm_virtual_network.corp.resource_group_name
  location                        = data.azurerm_virtual_network.corp.location
  size                            = "Standard_D2ls_v6"
  zone                            = "1"
  admin_username                  = "cdiradmin"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.client[count.index].id]
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    proxy_url        = local.proxy_url
    proxy_exclusions = local.proxy_exclusions
  }))

  admin_ssh_key {
    username   = "cdiradmin"
    public_key = trimspace(var.client_ssh_public_key)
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

  # Check the NIC policy is attached before bootstrap fetches packages.
  depends_on = [azurerm_network_interface_security_group_association.client]
}

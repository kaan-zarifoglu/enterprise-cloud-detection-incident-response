# The SOAR host remains private until ingress and egress are approved separately.
resource "azurerm_network_interface" "host" {
  count = var.host == null ? 0 : 1

  name                = "nic-cdir-soar-weu"
  resource_group_name = azurerm_resource_group.soar.name
  location            = azurerm_resource_group.soar.location
  tags                = local.tags

  ip_configuration {
    name                          = "host"
    subnet_id                     = azurerm_subnet.soar[0].id
    private_ip_address_allocation = local.network_access_enabled ? "Static" : "Dynamic"
    private_ip_address            = local.host_private_ip
  }

  depends_on = [
    azurerm_subnet_network_security_group_association.workload,
    azurerm_subnet_route_table_association.workload,
    azurerm_firewall_policy_rule_collection_group.soar,
  ]
}

resource "azurerm_linux_virtual_machine" "host" {
  count = var.host == null ? 0 : 1

  name                            = "vm-cdir-soar-weu"
  resource_group_name             = azurerm_resource_group.soar.name
  location                        = azurerm_resource_group.soar.location
  size                            = var.host.vm_size
  zone                            = var.host.zone
  disk_controller_type            = var.host.disk_controller_type
  admin_username                  = "cdiradmin"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.host[0].id]
  tags                            = local.tags

  admin_ssh_key {
    username   = "cdiradmin"
    public_key = trimspace(var.host.ssh_public_key)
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
    version   = var.host.image_version
  }
}

moved {
  from = azurerm_managed_disk.delivery_state
  to   = azurerm_managed_disk.delivery_state[0]
}

resource "azurerm_managed_disk" "delivery_state" {
  count = var.host == null ? 0 : 1

  name                          = "disk-cdir-soar-state-weu"
  resource_group_name           = azurerm_resource_group.soar.name
  location                      = azurerm_resource_group.soar.location
  storage_account_type          = "StandardSSD_LRS"
  create_option                 = "Empty"
  disk_size_gb                  = 32
  public_network_access_enabled = false
  network_access_policy         = "DenyAll"
  zone                          = var.host.zone
  tags                          = local.tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "host" {
  count = var.host == null ? 0 : 1

  managed_disk_id    = azurerm_managed_disk.delivery_state[0].id
  virtual_machine_id = azurerm_linux_virtual_machine.host[0].id
  lun                = 0
  caching            = "None"
}

locals {
  key_vault_probe_secret_name = "cdir-t21-probe"
  key_vault_probe_tags = {
    purpose = "temporary-key-vault-validation"
  }
}

resource "azurerm_user_assigned_identity" "key_vault_probe_reader" {
  provider = azurerm.corp
  count    = var.enable_key_vault_probe ? 1 : 0

  name                = "id-cdir-kv-probe-reader-weu"
  location            = data.azurerm_virtual_network.corp.location
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  tags                = local.key_vault_probe_tags
}

resource "azurerm_user_assigned_identity" "key_vault_probe_denied" {
  provider = azurerm.corp
  count    = var.enable_key_vault_probe ? 1 : 0

  name                = "id-cdir-kv-probe-denied-weu"
  location            = data.azurerm_virtual_network.corp.location
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  tags                = local.key_vault_probe_tags
}

resource "azurerm_role_assignment" "key_vault_probe_secret_reader" {
  provider = azurerm.security
  count    = var.enable_key_vault_probe ? 1 : 0

  scope                            = "${azurerm_key_vault.lab.id}/secrets/${local.key_vault_probe_secret_name}"
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = azurerm_user_assigned_identity.key_vault_probe_reader[0].principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_network_interface" "key_vault_probe" {
  provider = azurerm.corp
  count    = var.enable_key_vault_probe ? 1 : 0

  name                = "nic-cdir-kv-probe-weu"
  location            = data.azurerm_virtual_network.corp.location
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name
  tags                = local.key_vault_probe_tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = data.azurerm_subnet.corp_workload.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "key_vault_probe" {
  provider = azurerm.corp
  count    = var.enable_key_vault_probe ? 1 : 0

  name                            = "vm-cdir-kv-probe-weu"
  location                        = data.azurerm_virtual_network.corp.location
  resource_group_name             = data.azurerm_virtual_network.corp.resource_group_name
  size                            = "Standard_D2ls_v6"
  zone                            = "1"
  admin_username                  = "azureuser"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.key_vault_probe[0].id]
  tags                            = local.key_vault_probe_tags

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.key_vault_probe_ssh_public_key
  }

  identity {
    type = "UserAssigned"
    identity_ids = [
      azurerm_user_assigned_identity.key_vault_probe_reader[0].id,
      azurerm_user_assigned_identity.key_vault_probe_denied[0].id,
    ]
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  boot_diagnostics {}

  custom_data = base64encode(templatefile("${path.module}/scripts/key_vault_probe.py.tftpl", {
    vault_host       = trimsuffix(trimprefix(azurerm_key_vault.lab.vault_uri, "https://"), "/")
    endpoint_ip      = azurerm_private_endpoint.lab_vault.private_service_connection[0].private_ip_address
    secret_name      = local.key_vault_probe_secret_name
    reader_client_id = azurerm_user_assigned_identity.key_vault_probe_reader[0].client_id
    denied_client_id = azurerm_user_assigned_identity.key_vault_probe_denied[0].client_id
  }))

  depends_on = [
    azurerm_private_dns_zone_virtual_network_link.lab_vault_corp,
    azurerm_role_assignment.key_vault_probe_secret_reader,
  ]
}

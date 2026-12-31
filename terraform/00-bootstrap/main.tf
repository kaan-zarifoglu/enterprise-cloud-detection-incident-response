resource "azurerm_storage_container" "detection_state" {
  name                  = var.state_container_name
  storage_account_id    = local.state_storage_account_id
  container_access_type = "private"

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_role_assignment" "detection_state_writer" {
  scope                = azurerm_storage_container.detection_state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

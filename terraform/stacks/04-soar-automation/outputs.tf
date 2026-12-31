output "host_bootstrap" {
  description = "Non-secret IDs for the protected host configuration. Set the Logic App identity client ID after the managed identity exists."
  value = {
    api_client_id         = azuread_application.adapter.client_id
    playbook_object_id    = local.playbook_principal_id
    security_workspace_id = local.security_workspace_id
    state_disk_id         = one(azurerm_managed_disk.delivery_state[*].id)
  }
}

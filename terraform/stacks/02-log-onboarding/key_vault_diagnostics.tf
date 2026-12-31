resource "azurerm_monitor_diagnostic_setting" "lab_vault_audit" {
  provider = azurerm.security

  name                           = "diag-kv-cdir-lab-audit"
  target_resource_id             = azurerm_key_vault.lab.id
  log_analytics_workspace_id     = local.workspaces.security
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category = "AuditEvent"
  }
}

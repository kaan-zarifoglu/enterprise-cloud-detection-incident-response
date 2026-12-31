resource "azurerm_sentinel_log_analytics_workspace_onboarding" "security" {
  workspace_id                 = local.security_workspace_id
  customer_managed_key_enabled = false
  lifecycle {
    prevent_destroy = true
  }
}

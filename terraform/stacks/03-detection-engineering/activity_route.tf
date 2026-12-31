# Secondary route for the Security Activity Log's Administrative category.
resource "azurerm_monitor_diagnostic_setting" "security_activity_administrative" {
  name                       = "diag-cdir-security-activity-administrative"
  target_resource_id         = "/subscriptions/${var.security_subscription_id}"
  log_analytics_workspace_id = local.security_workspace_id

  enabled_log {
    category = "Administrative"
  }
}

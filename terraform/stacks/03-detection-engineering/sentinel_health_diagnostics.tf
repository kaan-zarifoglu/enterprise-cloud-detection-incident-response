# Sentinel health and audit data for scheduled-rule runtime evidence.
resource "azurerm_monitor_diagnostic_setting" "security_sentinel_health" {
  name                       = "diag-cdir-sentinel-health"
  target_resource_id         = "${local.security_workspace_id}/providers/Microsoft.SecurityInsights/settings/SentinelHealth"
  log_analytics_workspace_id = local.security_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  lifecycle {
    create_before_destroy = true
  }
}

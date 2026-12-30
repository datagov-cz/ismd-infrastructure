resource "azurerm_monitor_diagnostic_setting" "cae" {
  name                       = "diag-cae-${var.environment}"
  target_resource_id         = var.container_app_environment_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }
}

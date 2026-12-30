# App Insights Standard Web Tests fail against the AppGW (WinHTTP client, HTTP/2 ALPN incompatibility);
# the uptime probe Logic App posts availability events instead.
resource "azurerm_monitor_metric_alert" "availability" {
  for_each = var.availability_tests

  name                = "al-dia-availability-${each.key}-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.application_insights_id]
  description         = "Availability probe for ${each.value.url} failing (probed every 5 min from custom Logic App, results posted to AI).${local.runbook_link["availability"]}"
  severity            = 1
  frequency           = "PT5M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.insights/components"
    metric_name      = "availabilityResults/availabilityPercentage"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 100

    dimension {
      name     = "availabilityResult/name"
      operator = "Include"
      values   = [each.key]
    }
  }

  action {
    action_group_id = local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "la_ingestion_near_cap" {
  name                = "al-dia-la-ingestion-near-cap-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  description             = "Log Analytics daily ingestion at ≥80% of cap (${var.log_analytics_daily_cap_gb} GB). Raise the cap before ingestion silently stops at UTC midnight.${local.runbook_link["la-ingestion-near-cap"]}"
  severity                = local.enable_paging ? 1 : 2
  enabled                 = true
  evaluation_frequency    = "PT30M"
  window_duration         = "PT30M"
  scopes                  = [var.log_analytics_workspace_id]
  auto_mitigation_enabled = true

  criteria {
    # The Usage table keeps reporting when the workspace hits its cap; Quantity is in MB.
    query = <<-KQL
      Usage
      | where TimeGenerated > ago(24h)
      | where IsBillable == true
      | summarize TotalGB = sum(Quantity) / 1024.0
    KQL

    operator                = "GreaterThanOrEqual"
    threshold               = var.log_analytics_daily_cap_gb * 0.8
    time_aggregation_method = "Total"
    metric_measure_column   = "TotalGB"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [
      local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id
    ]
  }

  tags = local.common_tags
}

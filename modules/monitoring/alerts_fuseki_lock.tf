resource "azurerm_monitor_scheduled_query_rules_alert_v2" "fuseki_lock_stuck" {
  count = var.enable_fuseki_lock_alert ? 1 : 0

  name                = "al-dia-fuseki-lock-stuck-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  description             = "Fuseki has failed to get its TDB2 lock for 15+ minutes: a rollout deadlocked, or the new revision never took over. RDF reads may still be served by the old revision, or fail entirely.${local.runbook_link["fuseki-lock-stuck"]}"
  severity                = 1
  enabled                 = true
  evaluation_frequency    = "PT5M"
  window_duration         = "PT5M"
  scopes                  = [var.log_analytics_workspace_id]
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      ContainerAppConsoleLogs_CL
      | where ContainerAppName_s startswith "ismd-tool-fuseki-"
      | where Log_s has "Failed to get a lock" or Log_s has "fuseki-entrypoint: state=failed"
      | project TimeGenerated, ContainerAppName_s, RevisionName_s, Log_s
    KQL

    operator                = "GreaterThan"
    threshold               = 0
    time_aggregation_method = "Count"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 3
      number_of_evaluation_periods             = 3
    }
  }

  action {
    action_groups = [local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id]
  }

  tags = local.common_tags
}

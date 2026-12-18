resource "azurerm_monitor_scheduled_query_rules_alert_v2" "fuseki_backup_failed" {
  count = var.enable_fuseki_backup_alert ? 1 : 0

  name                = "al-dia-fuseki-backup-failed-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  description             = "The ismd-fuseki-backup-${var.environment} job failed, or no run uploaded or deliberately skipped in the last 26 hours. <a href=\"${local.runbook_url_base}fuseki-backup-failed.md\">📖 Runbook</a>"
  severity                = 2
  enabled                 = true
  evaluation_frequency    = "P1D"
  window_duration         = "P2D"
  scopes                  = [var.log_analytics_workspace_id]
  auto_mitigation_enabled = false

  criteria {
    query = <<-KQL
      let lines = ContainerAppConsoleLogs_CL
        | where ContainerGroupName_s startswith "ismd-fuseki-backup-${var.environment}-";
      let ok = toscalar(lines
        | where Log_s has "uploaded to daily" or Log_s has "skipped: Fuseki ping returned"
        | summarize max(TimeGenerated));
      let bad = toscalar(lines
        | where Log_s startswith "ERROR" or Log_s has "dump returned" or Log_s has "dump is empty"
            or (Log_s has "Fuseki ping returned" and Log_s !has "skipped")
        | summarize max(TimeGenerated));
      print LastOk = ok, LastFailure = bad
      | where isnull(LastOk) or LastOk < ago(26h) or (isnotnull(LastFailure) and LastFailure > LastOk)
    KQL

    operator                = "GreaterThan"
    threshold               = 0
    time_aggregation_method = "Count"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.quiet.id]
  }

  tags = local.common_tags
}

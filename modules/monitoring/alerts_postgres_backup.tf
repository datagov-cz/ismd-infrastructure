resource "azurerm_monitor_scheduled_query_rules_alert_v2" "postgres_backup_missing" {
  count = var.enable_postgres_backup_alert ? 1 : 0

  name                = "al-dia-postgres-backup-missing-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  description             = "No successful Postgres logical backup: the ismd-pg-backup-${var.environment} job uploaded nothing for Sunday's run.${local.runbook_link["postgres-backup-missing"]}"
  severity                = 2
  enabled                 = true
  evaluation_frequency    = "P1D"
  window_duration         = "P2D"
  scopes                  = [var.log_analytics_workspace_id]
  auto_mitigation_enabled = false

  criteria {
    query = <<-KQL
      ContainerAppConsoleLogs_CL
      | where ContainerGroupName_s startswith "ismd-pg-backup-${var.environment}-"
      | where Log_s has "uploaded to weekly"
      | summarize Uploads = count()
      | where Uploads == 0 and dayofweek(now()) == 1d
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

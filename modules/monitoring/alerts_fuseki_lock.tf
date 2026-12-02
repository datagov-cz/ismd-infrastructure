# Fuseki stuck on its TDB2 lock
#
# Why: TDB2 is single-writer and guards the dataset with an on-disk lock on the Azure Files share.
# A rollout that starts a new Fuseki while the old one still holds it deadlocks: the new replica
# crash-loops on the lock and the old revision is never retired. Twice this ran ~3 days unnoticed.
# With the image's lock handover (fuseki_lock_handover), the new replica waits instead, and the
# wait normally ends 1-4 minutes after the old one stops; if it doesn't, it gives up and logs
# "fuseki-entrypoint: state=failed".
#
# Signal: Fuseki's own console lines. "Failed to get a lock" is TDB2's message; the supervisor logs
# "state=failed" when it gives up (lock timeout, start timeout, or Fuseki dying). A normal handover
# produces lock lines for a few minutes only, so the alert needs them in three consecutive 5-minute
# windows (15+ minutes).
#
# Gated per env: only where the tool stack runs Fuseki.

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

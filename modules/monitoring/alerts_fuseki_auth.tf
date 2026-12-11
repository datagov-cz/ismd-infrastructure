# Fuseki does not log its 401s; the query matches the backend's "Fuseki HTTP error (status 401)" log line
# (FusekiSparqlExecutor.mapHttpFailure). If the backend changes that wording, this alert goes blind.
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "fuseki_auth_failure" {
  count = var.enable_fuseki_auth_alert ? 1 : 0

  name                = "al-dia-fuseki-auth-failure-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  description             = "The tool backend's Fuseki calls are being rejected with 401: the backend and Fuseki disagree on the Fuseki password. Reads and writes to RDF data fail.${local.runbook_link["fuseki-auth-failure"]}"
  severity                = 1
  enabled                 = true
  evaluation_frequency    = "PT5M"
  window_duration         = "PT10M"
  scopes                  = [var.log_analytics_workspace_id]
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      ContainerAppConsoleLogs_CL
      | where ContainerAppName_s startswith "ismd-tool-backend-"
      | where Log_s has "Fuseki HTTP error (status 401)"
      | project TimeGenerated, ContainerAppName_s, RevisionName_s, Log_s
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
    action_groups = [local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id]
  }

  tags = local.common_tags
}

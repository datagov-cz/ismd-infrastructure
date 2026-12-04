resource "azurerm_logic_app_workflow" "selftest" {
  name                = "logic-dia-selftest-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  tags = local.common_tags
}

resource "azurerm_logic_app_trigger_http_request" "selftest_in" {
  name         = "manual"
  logic_app_id = azurerm_logic_app_workflow.selftest.id

  schema = jsonencode({
    type = "object"
  })
}

resource "azurerm_logic_app_trigger_recurrence" "selftest_monthly" {
  name         = "monthly"
  logic_app_id = azurerm_logic_app_workflow.selftest.id

  frequency  = "Month"
  interval   = 1
  time_zone  = "Central European Standard Time"
  start_time = "2026-06-01T09:00:00Z"

  # A schedule block is incompatible with frequency = "Month"; cadence comes from start_time and interval only.
}

resource "azurerm_logic_app_action_custom" "selftest_post" {
  name         = "Post_synthetic_alert_to_main"
  logic_app_id = azurerm_logic_app_workflow.selftest.id

  body = jsonencode({
    type = "Http"
    inputs = {
      method = "POST"
      uri    = sensitive(azurerm_logic_app_trigger_http_request.alert_in.callback_url)
      body = {
        schemaId = "azureMonitorCommonAlertSchema"
        data = {
          essentials = {
            # Synthetic alertId: the "View alert details" link does not resolve.
            alertId             = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.AlertsManagement/alerts/synthetic-${var.environment}"
            alertRule           = "al-dia-selftest-${var.environment}"
            severity            = "Sev2"
            signalType          = "Synthetic"
            monitorCondition    = "Fired"
            monitorService      = "Self-test"
            alertTargetIDs      = [var.application_insights_id]
            originAlertId       = "synthetic-${var.environment}"
            firedDateTime       = "@{utcNow()}"
            description         = local.s.selftest_subtitle
            essentialsVersion   = "1.0"
            alertContextVersion = "1.0"
          }
          alertContext = {}
        }
      }
    }
    runAfter = {}
  })

  depends_on = [
    azurerm_logic_app_trigger_http_request.selftest_in,
  ]
}

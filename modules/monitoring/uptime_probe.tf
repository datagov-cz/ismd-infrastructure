locals {
  # `-` is treated specially in some workflow expressions, so action names use `_`.
  uptime_action_names = {
    for k, _ in var.availability_tests : k => replace(k, "-", "_")
  }
}

resource "azurerm_logic_app_workflow" "uptime" {
  count = length(var.availability_tests) > 0 ? 1 : 0

  name                = "logic-dia-uptime-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  enabled = var.uptime_enabled

  tags = local.common_tags
}

resource "azurerm_logic_app_trigger_recurrence" "uptime_5min" {
  count = length(var.availability_tests) > 0 ? 1 : 0

  name         = "Every_5_min"
  logic_app_id = azurerm_logic_app_workflow.uptime[0].id

  frequency = "Minute"
  interval  = 5
}

resource "azurerm_logic_app_action_custom" "probe" {
  for_each = var.availability_tests

  name         = "Probe_${local.uptime_action_names[each.key]}"
  logic_app_id = azurerm_logic_app_workflow.uptime[0].id

  body = jsonencode({
    type = "Http"
    inputs = {
      method = "GET"
      uri    = each.value.url
    }
    runAfter = {}
  })

  depends_on = [
    azurerm_logic_app_trigger_recurrence.uptime_5min,
  ]
}

resource "azurerm_logic_app_action_custom" "post_avail" {
  for_each = var.availability_tests

  name         = "Post_avail_${local.uptime_action_names[each.key]}"
  logic_app_id = azurerm_logic_app_workflow.uptime[0].id

  body = jsonencode({
    type = "Http"
    inputs = {
      method = "POST"
      uri    = "https://dc.services.visualstudio.com/v2/track"
      headers = {
        "Content-Type" = "application/json"
      }
      body = {
        name = "Microsoft.ApplicationInsights.Availability"
        time = "@{utcNow()}"
        iKey = var.app_insights_instrumentation_key
        tags = {
          "ai.operation.id" = "@{guid()}"
        }
        data = {
          baseType = "AvailabilityData"
          baseData = {
            ver  = 2
            id   = "@{guid()}"
            name = each.key
            # AI expects a .NET TimeSpan (HH:mm:ss.fffffff), not ISO 8601; the elapsed seconds are added to the epoch and formatted.
            duration     = "@{formatDateTime(addToTime('0001-01-01T00:00:00Z', div(sub(ticks(actions('Probe_${local.uptime_action_names[each.key]}')?['endTime']), ticks(actions('Probe_${local.uptime_action_names[each.key]}')?['startTime'])), 10000000), 'Second'), 'HH:mm:ss.fffffff')}"
            success      = "@{equals(coalesce(outputs('Probe_${local.uptime_action_names[each.key]}')?['statusCode'], 0), 200)}"
            runLocation  = var.location
            message      = "@{string(coalesce(outputs('Probe_${local.uptime_action_names[each.key]}')?['statusCode'], 'no-response'))}"
            properties   = {}
            measurements = {}
          }
        }
      }
    }
    runAfter = {
      "Probe_${local.uptime_action_names[each.key]}" = ["Succeeded", "Failed", "TimedOut"]
    }
  })

  depends_on = [
    azurerm_logic_app_action_custom.probe,
  ]
}

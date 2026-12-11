# The Teams API connection must be authorized manually in the portal after creation; until then the post action fails.
resource "azurerm_api_connection" "teams" {
  name                = "apic-teams-${var.environment}"
  resource_group_name = var.resource_group_name
  managed_api_id      = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Web/locations/${var.location}/managedApis/teams"

  display_name = "Teams (DIA Alerts ${upper(var.environment)})"

  lifecycle {
    ignore_changes = [
      parameter_values,
    ]
  }

  tags = local.common_tags
}

data "azurerm_client_config" "current" {}

resource "azurerm_logic_app_workflow" "teams_notifier" {
  name                = "logic-dia-teams-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  workflow_parameters = {
    "$connections" = jsonencode({
      defaultValue = {}
      type         = "Object"
    })
  }

  parameters = {
    "$connections" = jsonencode({
      teams = {
        connectionId   = azurerm_api_connection.teams.id
        connectionName = "teams"
        id             = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Web/locations/${var.location}/managedApis/teams"
      }
    })
  }

  tags = local.common_tags
}

resource "azurerm_logic_app_trigger_http_request" "alert_in" {
  name         = "manual"
  logic_app_id = azurerm_logic_app_workflow.teams_notifier.id

  schema = jsonencode({
    type = "object"
    properties = {
      data = {
        type = "object"
      }
    }
  })
}

resource "azurerm_logic_app_action_custom" "process_alert" {
  name         = "Process_alert"
  logic_app_id = azurerm_logic_app_workflow.teams_notifier.id

  body = jsonencode({
    type = "If"
    expression = {
      or = [
        {
          not = [
            {
              equals = [
                "@triggerBody()?['data']?['essentials']?['monitorCondition']",
                "Resolved"
              ]
            }
          ]
        },
        {
          contains = [
            "Sev0,Sev1",
            "@triggerBody()?['data']?['essentials']?['severity']"
          ]
        }
      ]
    }
    actions = {
      Post_alert_to_channel = {
        type = "ApiConnection"
        inputs = {
          host = {
            connection = {
              name = "@parameters('$connections')['teams']['connectionId']"
            }
          }
          method = "post"
          path   = "/beta/teams/${var.teams_group_id}/channels/${var.teams_channel_id}/messages"
          body = {
            body = {
              content     = local.card_content_full
              contentType = "html"
            }
          }
        }
        runAfter = {}
      }
    }
    else = {
      actions = {}
    }
    runAfter = {}
  })

  depends_on = [
    azurerm_logic_app_trigger_http_request.alert_in,
  ]
}

data "azapi_resource_action" "alert_in_url" {
  type                             = "Microsoft.Logic/workflows/triggers@2019-05-01"
  resource_id                      = azurerm_logic_app_trigger_http_request.alert_in.id
  action                           = "listCallbackUrl"
  sensitive_response_export_values = ["value"]
}

locals {
  alert_in_url = data.azapi_resource_action.alert_in_url.sensitive_output.value
}

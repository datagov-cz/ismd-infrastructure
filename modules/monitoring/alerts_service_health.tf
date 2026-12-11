# Subscription-scoped, so one rule covers every env; create it in one env only.
resource "azurerm_monitor_activity_log_alert" "service_health" {
  count               = var.enable_service_health_alerts ? 1 : 0
  name                = "al-dia-service-health"
  resource_group_name = var.resource_group_name
  location            = "global"
  scopes              = ["/subscriptions/${data.azurerm_client_config.current.subscription_id}"]
  description         = "Azure Service Health notice (planned maintenance, incident, action required, security) for a service in this subscription. Planned maintenance on Postgres restarts the server; Keycloak, tool backend and AI lose the database for a few minutes."

  criteria {
    category = "ServiceHealth"

    service_health {
      events    = ["Maintenance", "Incident", "ActionRequired", "Security"]
      locations = ["Germany West Central", "North Europe", "Global"]
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

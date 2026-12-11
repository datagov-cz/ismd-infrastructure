data "azurerm_subscription" "current" {}

# Processing rules match the resource an alert fired on, which spans several resource groups, so scope is the
# subscription and the condition selects by the rule's resource group.
resource "azurerm_monitor_alert_processing_rule_suppression" "env_off" {
  count = var.enable_notification_switch ? 1 : 0

  name                = "apr-dia-env-off-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [data.azurerm_subscription.current.id]
  enabled             = var.suppress_notifications
  description         = "Suppresses ${var.environment} alert notifications while the environment is switched off (terraw ${var.environment} on|off)."

  condition {
    alert_rule_id {
      operator = "Contains"
      values   = ["/resourceGroups/${var.resource_group_name}/"]
    }
    # The service-health alert covers the whole subscription and stays active while the environment is off.
    alert_rule_name {
      operator = "NotEquals"
      values   = ["al-dia-service-health"]
    }
  }

  tags = local.common_tags
}

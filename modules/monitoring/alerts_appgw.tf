locals {
  appgw_alerts_enabled = var.application_gateway_id != ""

  # The two metrics name the backend dimension differently: BackendHttpSetting (settings name)
  # vs BackendSettingsPool (pool~settings).
  appgw_backend_http_settings  = [for b in var.appgw_backend_settings : b.http_settings]
  appgw_backend_settings_pools = [for b in var.appgw_backend_settings : "${b.pool}~${b.http_settings}"]
}

resource "azurerm_monitor_metric_alert" "appgw_unhealthy_backend" {
  count = local.appgw_alerts_enabled ? 1 : 0

  name                = "al-dia-appgw-backend-unhealthy-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.application_gateway_id]
  description         = "Application Gateway has unhealthy hosts in a backend pool for >3 min. One or more apps are failing health probes — users likely seeing errors.${local.runbook_link["appgw-backend-unhealthy"]}"
  severity            = 1
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Network/applicationGateways"
    metric_name      = "UnhealthyHostCount"
    aggregation      = "Average" # UnhealthyHostCount only accepts Average per the metric definition.
    operator         = "GreaterThan"
    threshold        = 0

    # The gateway is shared by all envs; without this filter another env's unhealthy backend fires this alert.
    dynamic "dimension" {
      for_each = length(local.appgw_backend_settings_pools) > 0 ? [1] : []
      content {
        name     = "BackendSettingsPool"
        operator = "Include"
        values   = local.appgw_backend_settings_pools
      }
    }
  }

  action {
    action_group_id = local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

# BackendResponseStatus counts only codes the backend returned, not gateway-generated ones (502, WAF 403/503);
# the gateway-wide ResponseStatus metric cannot be attributed to one env.
resource "azurerm_monitor_metric_alert" "appgw_5xx" {
  count = local.appgw_alerts_enabled ? 1 : 0

  name                = "al-dia-appgw-5xx-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.application_gateway_id]
  description         = "Application Gateway: a ${var.environment} backend returned > 5 5xx responses in 5m. Backend app is erroring (gateway-generated 5xx like 502/WAF are not counted here).${local.runbook_link["appgw-5xx"]}"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Network/applicationGateways"
    metric_name      = "BackendResponseStatus"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 5

    dimension {
      name     = "HttpStatusGroup"
      operator = "Include"
      values   = ["5xx"]
    }

    dynamic "dimension" {
      for_each = length(local.appgw_backend_http_settings) > 0 ? [1] : []
      content {
        name     = "BackendHttpSetting"
        operator = "Include"
        values   = local.appgw_backend_http_settings
      }
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

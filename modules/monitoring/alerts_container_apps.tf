resource "azurerm_monitor_metric_alert" "replicas_zero" {
  for_each = var.container_apps

  name                = "al-dia-${each.key}-replicas-zero-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value.id]
  description         = "Replica count on ${each.value.name} is zero (app is not serving).${local.runbook_link["replicas-zero"]}"
  severity            = 1
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.app/containerapps"
    metric_name      = "Replicas"
    aggregation      = "Average"
    operator         = "LessThanOrEqual"
    threshold        = 0
  }

  action {
    action_group_id = local.enable_paging ? azurerm_monitor_action_group.paging[0].id : azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

# Non-prod apps scale toward zero, and cold-start transients emit stray 5xx, so non-prod needs a higher threshold.
resource "azurerm_monitor_metric_alert" "http_5xx" {
  for_each = var.container_apps

  name                = "al-dia-${each.key}-5xx-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value.id]
  description         = "HTTP 5xx responses on ${each.value.name}.${local.runbook_link["http-5xx"]}"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.app/containerapps"
    metric_name      = "Requests"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = var.environment == "prod" ? 0 : 3

    dimension {
      name     = "statusCodeCategory"
      operator = "Include"
      values   = ["5xx"]
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

resource "azurerm_monitor_metric_alert" "cpu_high" {
  for_each = var.container_apps

  name                = "al-dia-${each.key}-cpu-high-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value.id]
  description         = "CPU usage sustained high on ${each.value.name} (>80% of 1 vCPU equivalent over 15m).${local.runbook_link["cpu-high"]}"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.app/containerapps"
    metric_name      = "UsageNanoCores"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 800000000 # 0.8 vCPU equivalent in nanocores
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

resource "azurerm_monitor_metric_alert" "restart_count" {
  for_each = var.container_apps

  name                = "al-dia-${each.key}-restart-count-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value.id]
  description         = "Replicas on ${each.value.name} are restarting (>3 in 15m). Could be a crashloop or aggressive readiness-probe failures.${local.runbook_link["restart-count"]}"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.app/containerapps"
    metric_name      = "RestartCount"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 3
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

resource "azurerm_monitor_metric_alert" "memory_high" {
  for_each = var.container_apps

  name                = "al-dia-${each.key}-memory-high-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value.id]
  description         = "Memory usage sustained high on ${each.value.name} (>85% of ${each.value.memory_gib} GiB allocation, sustained 15m).${local.runbook_link["memory-high"]}"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "microsoft.app/containerapps"
    metric_name      = "WorkingSetBytes"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = floor(each.value.memory_gib * 1073741824 * 0.85)
  }

  action {
    action_group_id = azurerm_monitor_action_group.quiet.id
  }

  tags = local.common_tags
}

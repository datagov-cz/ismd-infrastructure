# Dev's B1ms allows 50 connections, shared by tool, keycloak and ai; size new pools against it.
resource "azurerm_postgresql_flexible_server" "tool" {
  name                = "ismd-tool-postgres-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  version             = "16"

  administrator_login = var.postgres_admin_user
  # Write-only: Azure re-applies it only when the _version changes.
  administrator_password_wo         = var.postgres_admin_password
  administrator_password_wo_version = var.postgres_admin_password_version

  sku_name   = var.postgres_sku_name
  storage_mb = var.postgres_storage_mb

  backup_retention_days        = var.environment == "prod" ? 35 : 7
  geo_redundant_backup_enabled = var.environment == "prod"

  zone = "1"

  public_network_access_enabled = true

  # Times are UTC; day_of_week 0 = Sunday.
  dynamic "maintenance_window" {
    for_each = var.maintenance_window == null ? [] : [var.maintenance_window]
    content {
      day_of_week  = maintenance_window.value.day_of_week
      start_hour   = maintenance_window.value.start_hour
      start_minute = maintenance_window.value.start_minute
    }
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Database"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    # Rotation: set the new KV version, bump postgres_admin_password_version, apply, then
    # create a new revision on every consuming app (a restart does not re-resolve KV references).
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_configuration" "unaccent" {
  name      = "azure.extensions"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "UNACCENT"
}

# Reaps orphaned connections; dev's B1ms has only 50 slots.
# Milliseconds; keep longer than the pool keepalive so healthy connections are not churned.
resource "azurerm_postgresql_flexible_server_configuration" "idle_session_timeout" {
  name      = "idle_session_timeout"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "600000"
}

resource "azurerm_postgresql_flexible_server_configuration" "idle_in_transaction_session_timeout" {
  name      = "idle_in_transaction_session_timeout"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "300000"
}

resource "azurerm_postgresql_flexible_server_configuration" "log_line_prefix" {
  name      = "log_line_prefix"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "%t-%c-user=%u,db=%d,client=%h,app=%a-"
}

# "mod" or "all" would log every Hibernate/Keycloak write and exceed the Log Analytics daily cap.
resource "azurerm_postgresql_flexible_server_configuration" "log_statement" {
  name      = "log_statement"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "ddl"
}

resource "azurerm_postgresql_flexible_server_configuration" "query_store_capture" {
  name      = "pg_qs.query_capture_mode"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "top"
}

resource "azurerm_postgresql_flexible_server_configuration" "wait_sampling_capture" {
  name      = "pgms_wait_sampling.query_capture_mode"
  server_id = azurerm_postgresql_flexible_server.tool.id
  value     = "all"
}

resource "azurerm_monitor_diagnostic_setting" "postgres" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-postgres-${var.environment}"
  target_resource_id         = azurerm_postgresql_flexible_server.tool.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "PostgreSQLLogs"
  }

  enabled_log {
    category = "PostgreSQLFlexQueryStoreRuntime"
  }

  enabled_log {
    category = "PostgreSQLFlexQueryStoreWaitStats"
  }

  enabled_log {
    category = "PostgreSQLQueryStoreSqlText"
  }
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "app_outbound" {
  for_each         = toset(var.app_outbound_ips)
  name             = "app-${replace(each.value, ".", "-")}"
  server_id        = azurerm_postgresql_flexible_server.tool.id
  start_ip_address = each.value
  end_ip_address   = each.value
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "admin" {
  for_each         = toset(var.admin_allowed_ips)
  name             = "admin-${replace(each.value, ".", "-")}"
  server_id        = azurerm_postgresql_flexible_server.tool.id
  start_ip_address = each.value
  end_ip_address   = each.value
}

# Do not switch to VNet integration (delegated_subnet_id): it forces server replacement (data loss).
# The zone is linked to this environment's VNet only, so the FQDN resolves to the private IP
# inside the VNet and to the public IP outside it.
resource "azurerm_private_dns_zone" "postgres" {
  name                = "privatelink.postgres.database.azure.com"
  resource_group_name = var.resource_group_name

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Database"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgres" {
  name                  = "ismd-vnet-${var.environment}-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.postgres.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Database"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_private_endpoint" "postgres" {
  name                = "${azurerm_postgresql_flexible_server.tool.name}-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${azurerm_postgresql_flexible_server.tool.name}-psc"
    private_connection_resource_id = azurerm_postgresql_flexible_server.tool.id
    subresource_names              = ["postgresqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.postgres.id]
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Database"
    ManagedBy   = "Terraform"
  }
}

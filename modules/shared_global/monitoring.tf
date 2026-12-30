resource "azurerm_storage_account" "monitoring" {
  name                            = "ismdmonglobal"
  resource_group_name             = azurerm_resource_group.shared_global.name
  location                        = azurerm_resource_group.shared_global.location
  account_tier                    = "Standard"
  account_kind                    = "StorageV2"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true # required for diagnostic settings export

  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  tags = {
    Environment = "shared-global"
    ManagedBy   = "Terraform"
    Component   = "Monitoring"
  }
}

# Azure creates the insights-logs-<category> containers itself; the rules below match their prefixes.
resource "azurerm_storage_management_policy" "monitoring" {
  storage_account_id = azurerm_storage_account.monitoring.id

  rule {
    name    = "appgw-access-logs-90d"
    enabled = true
    filters {
      prefix_match = ["insights-logs-applicationgatewayaccesslog/"]
      blob_types   = ["blockBlob"]
    }
    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = 90
      }
    }
  }

  rule {
    name    = "keyvault-audit-logs-90d"
    enabled = true
    filters {
      prefix_match = ["insights-logs-auditevent/"]
      blob_types   = ["blockBlob"]
    }
    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = 90
      }
    }
  }

  rule {
    name    = "appgw-firewall-logs-90d"
    enabled = true
    filters {
      prefix_match = ["insights-logs-applicationgatewayfirewalllog/"]
      blob_types   = ["blockBlob"]
    }
    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = 90
      }
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "appgw_access" {
  name               = "diag-appgw-access-to-storage"
  target_resource_id = azurerm_application_gateway.appgw.id
  storage_account_id = azurerm_storage_account.monitoring.id

  enabled_log {
    category = "ApplicationGatewayAccessLog"
  }

  enabled_log {
    category = "ApplicationGatewayFirewallLog"
  }
}

resource "azurerm_monitor_diagnostic_setting" "keyvault" {
  name               = "diag-keyvault-to-storage"
  target_resource_id = azurerm_key_vault.global.id
  storage_account_id = azurerm_storage_account.monitoring.id

  enabled_log {
    category = "AuditEvent"
  }
}

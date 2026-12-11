resource "azurerm_storage_account" "monitoring" {
  name                            = "ismdmonitoring${var.environment}"
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_kind                    = "StorageV2"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true
  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  tags = local.common_tags
}

resource "azurerm_storage_table" "alert_state" {
  name               = "alertstate"
  storage_account_id = azurerm_storage_account.monitoring.id
}

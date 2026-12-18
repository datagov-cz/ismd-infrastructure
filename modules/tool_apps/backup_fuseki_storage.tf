locals {
  fuseki_backup_enabled = var.deploy_fuseki && var.enable_fuseki_backups
}

resource "azurerm_storage_account" "fuseki_backup" {
  count               = local.fuseki_backup_enabled ? 1 : 0
  name                = "ismdfusekibackup${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  account_tier             = "Standard"
  account_kind             = "StorageV2"
  account_replication_type = var.environment == "prod" ? "GRS" : "LRS"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true

  blob_properties {
    versioning_enabled = true
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "FusekiBackup"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_storage_container" "fuseki_backup_daily" {
  count                 = local.fuseki_backup_enabled ? 1 : 0
  name                  = "daily"
  storage_account_id    = azurerm_storage_account.fuseki_backup[0].id
  container_access_type = "private"
}

resource "azurerm_storage_container" "fuseki_backup_monthly" {
  count                 = local.fuseki_backup_enabled ? 1 : 0
  name                  = "monthly"
  storage_account_id    = azurerm_storage_account.fuseki_backup[0].id
  container_access_type = "private"
}

resource "azurerm_storage_container_immutability_policy" "fuseki_backup_daily" {
  count                                 = local.fuseki_backup_enabled ? 1 : 0
  storage_container_resource_manager_id = azurerm_storage_container.fuseki_backup_daily[0].id
  immutability_period_in_days           = var.fuseki_backup_daily_retention_days
  protected_append_writes_all_enabled   = false
  locked                                = false
}

resource "azurerm_storage_container_immutability_policy" "fuseki_backup_monthly" {
  count                                 = local.fuseki_backup_enabled ? 1 : 0
  storage_container_resource_manager_id = azurerm_storage_container.fuseki_backup_monthly[0].id
  immutability_period_in_days           = var.fuseki_backup_monthly_retention_days
  protected_append_writes_all_enabled   = false
  locked                                = false
}

resource "azurerm_storage_management_policy" "fuseki_backup" {
  count              = local.fuseki_backup_enabled ? 1 : 0
  storage_account_id = azurerm_storage_account.fuseki_backup[0].id

  rule {
    name    = "daily-retention"
    enabled = true

    filters {
      prefix_match = ["daily/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        delete_after_days_since_creation_greater_than = var.fuseki_backup_daily_retention_days
      }
      version {
        delete_after_days_since_creation = var.fuseki_backup_daily_retention_days
      }
    }
  }

  rule {
    name    = "monthly-retention"
    enabled = true

    filters {
      prefix_match = ["monthly/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        delete_after_days_since_creation_greater_than = var.fuseki_backup_monthly_retention_days
      }
      version {
        delete_after_days_since_creation = var.fuseki_backup_monthly_retention_days
      }
    }
  }
}

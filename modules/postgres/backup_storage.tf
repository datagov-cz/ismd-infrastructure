# Immutability period and lifecycle delete age must be equal: a blob inside its immutability
# window cannot be deleted, so a shorter lifecycle age silently leaves blobs forever.
# The immutability policies are unlocked on purpose: a locked policy can never be shortened or removed.

resource "azurerm_storage_account" "backup" {
  count               = var.enable_logical_backups ? 1 : 0
  name                = "ismdpgbackup${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  account_tier             = "Standard"
  account_kind             = "StorageV2"
  account_replication_type = var.environment == "prod" ? "GRS" : "LRS"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true # the job authenticates with the account key

  blob_properties {
    versioning_enabled = true
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "DatabaseBackup"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_storage_container" "backup_weekly" {
  count                 = var.enable_logical_backups ? 1 : 0
  name                  = "weekly"
  storage_account_id    = azurerm_storage_account.backup[0].id
  container_access_type = "private"
}

resource "azurerm_storage_container" "backup_monthly" {
  count                 = var.enable_logical_backups ? 1 : 0
  name                  = "monthly"
  storage_account_id    = azurerm_storage_account.backup[0].id
  container_access_type = "private"
}

resource "azurerm_storage_container_immutability_policy" "backup_weekly" {
  count                                 = var.enable_logical_backups ? 1 : 0
  storage_container_resource_manager_id = azurerm_storage_container.backup_weekly[0].id
  immutability_period_in_days           = var.backup_weekly_retention_days
  protected_append_writes_all_enabled   = false
  locked                                = false
}

resource "azurerm_storage_container_immutability_policy" "backup_monthly" {
  count                                 = var.enable_logical_backups ? 1 : 0
  storage_container_resource_manager_id = azurerm_storage_container.backup_monthly[0].id
  immutability_period_in_days           = var.backup_monthly_retention_days
  protected_append_writes_all_enabled   = false
  locked                                = false
}

# Azure matches prefix_match against the container name, so "weekly/" covers the whole container.
resource "azurerm_storage_management_policy" "backup" {
  count              = var.enable_logical_backups ? 1 : 0
  storage_account_id = azurerm_storage_account.backup[0].id

  rule {
    name    = "weekly-retention"
    enabled = true

    filters {
      prefix_match = ["weekly/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        delete_after_days_since_creation_greater_than = var.backup_weekly_retention_days
      }
      version {
        delete_after_days_since_creation = var.backup_weekly_retention_days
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
        delete_after_days_since_creation_greater_than = var.backup_monthly_retention_days
      }
      version {
        delete_after_days_since_creation = var.backup_monthly_retention_days
      }
    }
  }
}

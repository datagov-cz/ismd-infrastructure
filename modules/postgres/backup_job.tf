# The passphrase exists only in ismd-kv-<env>/pg-backup-encryption-key; losing it makes every dump unreadable.
# Decrypt: openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -pass env:BACKUP_KEY -in X.dump.enc
# Two stock images: postgres:16 has pg_dump and openssl but no uploader, azure-cli has az but no pg_dump.
# The init container dumps straight into openssl, so plaintext never touches the shared EmptyDir volume.

locals {
  backup_date_fmt = "%Y-%m-%d"

  # The admin login is a member of every per-app role, so it can dump every database.
  backup_dump_script = <<-SCRIPT
    set -euo pipefail
    mkdir -p /dumps
    for db in $DATABASES; do
      echo "dumping $db"
      pg_dump -Fc -h "$PGHOST" -U "$PGUSER" -d "$db" \
        | openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt -pass env:BACKUP_KEY \
          -out "/dumps/$db-$(date -u +${local.backup_date_fmt}).dump.enc"
    done
    ls -l /dumps
  SCRIPT

  backup_upload_script = <<-SCRIPT
    set -eu
    az storage blob upload-batch --destination weekly --source /dumps \
      --account-name "$ACCOUNT" --account-key "$STORAGE_KEY" --overwrite false --output none
    echo "uploaded to weekly"
    if [ "$(date -u +%d)" -le 7 ]; then
      az storage blob upload-batch --destination monthly --source /dumps \
        --account-name "$ACCOUNT" --account-key "$STORAGE_KEY" --overwrite false --output none
      echo "uploaded to monthly"
    fi
    az storage blob list --container-name weekly --account-name "$ACCOUNT" \
      --account-key "$STORAGE_KEY" --query "[].name" --output tsv
  SCRIPT
}

resource "azurerm_user_assigned_identity" "backup_kv" {
  count               = var.enable_logical_backups ? 1 : 0
  name                = "ismd-pg-backup-${var.environment}-kv"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "DatabaseBackup-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app_job" "backup" {
  count                        = var.enable_logical_backups ? 1 : 0
  name                         = "ismd-pg-backup-${var.environment}"
  resource_group_name          = var.resource_group_name
  location                     = var.location
  container_app_environment_id = var.container_app_environment_id

  # Left unset, Azure reports "Consumption" and every plan shows a diff.
  workload_profile_name = "Consumption"

  replica_timeout_in_seconds = 1800
  replica_retry_limit        = 1

  schedule_trigger_config {
    cron_expression          = var.backup_cron_expression
    parallelism              = 1
    replica_completion_count = 1
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.backup_kv[0].id]
  }

  secret {
    name                = "pgpassword"
    key_vault_secret_id = var.backup_postgres_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.backup_kv[0].id
  }

  secret {
    name                = "backupkey"
    key_vault_secret_id = var.backup_encryption_key_kv_secret_id
    identity            = azurerm_user_assigned_identity.backup_kv[0].id
  }

  secret {
    name  = "storagekey"
    value = azurerm_storage_account.backup[0].primary_access_key
  }

  template {
    volume {
      name         = "dumps"
      storage_type = "EmptyDir"
    }

    init_container {
      name    = "dump"
      image   = "postgres:16"
      cpu     = 0.5
      memory  = "1Gi"
      command = ["/bin/bash", "-c"]
      args    = [local.backup_dump_script]

      env {
        name  = "PGHOST"
        value = azurerm_postgresql_flexible_server.tool.fqdn
      }

      env {
        name  = "PGUSER"
        value = var.postgres_admin_user
      }

      env {
        name        = "PGPASSWORD"
        secret_name = "pgpassword"
      }

      env {
        name        = "BACKUP_KEY"
        secret_name = "backupkey"
      }

      env {
        name  = "PGSSLMODE"
        value = "require"
      }

      env {
        name  = "DATABASES"
        value = join(" ", var.backup_databases)
      }

      volume_mounts {
        name = "dumps"
        path = "/dumps"
      }
    }

    container {
      name    = "upload"
      image   = "mcr.microsoft.com/azure-cli:latest"
      cpu     = 0.5
      memory  = "1Gi"
      command = ["/bin/sh", "-c"]
      args    = [local.backup_upload_script]

      env {
        name  = "ACCOUNT"
        value = azurerm_storage_account.backup[0].name
      }

      env {
        name        = "STORAGE_KEY"
        secret_name = "storagekey"
      }

      volume_mounts {
        name = "dumps"
        path = "/dumps"
      }
    }
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "DatabaseBackup"
    ManagedBy   = "Terraform"
  }
}

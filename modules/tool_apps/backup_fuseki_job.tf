locals {
  fuseki_backup_date_fmt = "%Y-%m-%dT%H%M"

  fuseki_backup_dump_script = <<-SCRIPT
    set -eu
    auth() { printf 'user = "%s:%s"\n' "$FUSEKI_USERNAME" "$FUSEKI_PASSWORD"; }
    ping=$(curl -s -o /dev/null -w '%%{http_code}' --max-time 30 "$FUSEKI_PING_URL" || true)
    if [ "$ping" != "200" ]; then
      if [ "$SKIP_IF_UNREACHABLE" = "true" ]; then
        echo "skipped: Fuseki ping returned $ping"
        exit 0
      fi
      echo "Fuseki ping returned $ping" >&2
      exit 1
    fi
    raw=/dumps/raw.nq
    code=$(auth | curl -s -K - -o "$raw" -w '%%{http_code}' --max-time 600 -H 'Accept: application/n-quads' "$FUSEKI_URL/data")
    [ "$code" = "200" ] || { echo "dump returned $code" >&2; exit 1; }
    lines=$(wc -l < "$raw")
    [ "$lines" -gt 0 ] || { echo "dump is empty" >&2; exit 1; }
    out="/dumps/fuseki-ismd-tool-dataset-$(date -u +${local.fuseki_backup_date_fmt}).nq.gz"
    gzip -9 -c "$raw" > "$out"
    gzip -t "$out"
    rm -f "$raw"
    echo "status=$code lines=$lines gzip_bytes=$(wc -c < "$out") sha256=$(sha256sum "$out" | cut -d' ' -f1)"
  SCRIPT

  fuseki_backup_upload_script = <<-SCRIPT
    set -eu
    if [ -z "$(ls -A /dumps)" ]; then
      echo "nothing to upload"
      exit 0
    fi
    az storage blob upload-batch --destination daily --source /dumps \
      --account-name "$ACCOUNT" --account-key "$STORAGE_KEY" --overwrite false --output none
    echo "uploaded to daily"
    if [ "$(date -u +%d)" = "01" ]; then
      az storage blob upload-batch --destination monthly --source /dumps \
        --account-name "$ACCOUNT" --account-key "$STORAGE_KEY" --overwrite false --output none
      echo "uploaded to monthly"
    fi
    az storage blob list --container-name daily --account-name "$ACCOUNT" \
      --account-key "$STORAGE_KEY" --query "[].name" --output tsv
  SCRIPT
}

resource "azurerm_user_assigned_identity" "fuseki_backup_kv" {
  count               = local.fuseki_backup_enabled ? 1 : 0
  name                = "ismd-fuseki-backup-${var.environment}-kv"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "FusekiBackup-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app_job" "fuseki_backup" {
  count                        = local.fuseki_backup_enabled ? 1 : 0
  name                         = "ismd-fuseki-backup-${var.environment}"
  resource_group_name          = var.resource_group_name
  location                     = var.location
  container_app_environment_id = var.container_app_environment_id

  workload_profile_name = "Consumption"

  replica_timeout_in_seconds = 1800
  replica_retry_limit        = 1

  schedule_trigger_config {
    cron_expression          = var.fuseki_backup_cron_expression
    parallelism              = 1
    replica_completion_count = 1
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.fuseki_backup_kv[0].id]
  }

  secret {
    name                = "fuseki-password"
    key_vault_secret_id = var.fuseki_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.fuseki_backup_kv[0].id
  }

  secret {
    name  = "storagekey"
    value = azurerm_storage_account.fuseki_backup[0].primary_access_key
  }

  template {
    volume {
      name         = "dumps"
      storage_type = "EmptyDir"
    }

    init_container {
      name    = "dump"
      image   = "curlimages/curl:8.11.1"
      cpu     = 0.5
      memory  = "1Gi"
      command = ["/bin/sh", "-c"]
      args    = [local.fuseki_backup_dump_script]

      env {
        name  = "FUSEKI_URL"
        value = "https://ismd-tool-fuseki-${var.environment}.internal.${var.container_app_environment_default_domain}/ismd-tool-dataset"
      }

      env {
        name  = "FUSEKI_PING_URL"
        value = "https://ismd-tool-fuseki-${var.environment}.internal.${var.container_app_environment_default_domain}/$/ping"
      }

      env {
        name  = "FUSEKI_USERNAME"
        value = var.fuseki_username
      }

      env {
        name        = "FUSEKI_PASSWORD"
        secret_name = "fuseki-password"
      }

      env {
        name  = "SKIP_IF_UNREACHABLE"
        value = tostring(var.fuseki_backup_skip_if_unreachable)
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
      args    = [local.fuseki_backup_upload_script]

      env {
        name  = "ACCOUNT"
        value = azurerm_storage_account.fuseki_backup[0].name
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

  lifecycle {
    precondition {
      condition     = var.fuseki_password_kv_secret_id != ""
      error_message = "enable_fuseki_backups needs fuseki_password_kv_secret_id."
    }
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "FusekiBackup"
    ManagedBy   = "Terraform"
  }
}

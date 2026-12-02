# Postgres databases for the tool stack.
#
# The SERVER itself lives in modules/postgres (extracted 2026-08-12) — it is a
# shared per-env resource backing tool, keycloak and the AI app, so "tool" no
# longer owns it. This module only creates the databases it needs, against the
# server id injected from the env root. Server-level config (extensions, idle
# timeouts) and the firewall rules moved with the server.
#
# Per-app LOGIN roles are created by SQL, not Terraform — see db/user-separation/.

# Create the application database
resource "azurerm_postgresql_flexible_server_database" "tool" {
  count     = var.deploy_postgres ? 1 : 0
  name      = var.postgres_db_name
  server_id = var.postgres_server_id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_postgresql_flexible_server_database" "keycloak" {
  count     = var.deploy_postgres && var.deploy_keycloak ? 1 : 0
  name      = var.keycloak_db_name
  server_id = var.postgres_server_id
  charset   = "UTF8"
  collation = "en_US.utf8"
}


# Storage Account for Fuseki data persistence
resource "azurerm_storage_account" "fuseki" {
  count                    = var.deploy_fuseki ? 1 : 0
  name                     = "ismdtoolfuseki${var.environment}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = var.environment == "prod" ? "GRS" : "LRS"
  min_tls_version          = "TLS1_2"

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Fuseki"
    ManagedBy   = "Terraform"
  }
}

# File Share for Fuseki databases
resource "azurerm_storage_share" "fuseki_data" {
  count              = var.deploy_fuseki ? 1 : 0
  name               = "fuseki-data"
  storage_account_id = azurerm_storage_account.fuseki[0].id
  quota              = 5 # 5GB should be enough for dev
}

# Container App Environment Storage for Fuseki
resource "azurerm_container_app_environment_storage" "fuseki" {
  count                        = var.deploy_fuseki ? 1 : 0
  name                         = "fuseki-storage"
  container_app_environment_id = var.container_app_environment_id
  account_name                 = azurerm_storage_account.fuseki[0].name
  share_name                   = azurerm_storage_share.fuseki_data[0].name
  access_key                   = azurerm_storage_account.fuseki[0].primary_access_key
  access_mode                  = "ReadWrite"
}
locals {
  fuseki_auth_configured = var.deploy_fuseki && var.fuseki_password_kv_secret_id != ""
  fuseki_auth_enforced   = local.fuseki_auth_configured && var.fuseki_auth_enforced
  fuseki_probe_port      = var.fuseki_lock_handover ? 3031 : 3030
  fuseki_probe_path      = var.fuseki_lock_handover ? "/" : "/$/ping"
}

# Fuseki's own identity for reading fuseki-password from the per-env vault. Created as soon as
# the secret id is set, but attached to the app only when enforcement is on, so its access
# policy (environments/<env>/keyvault.tf) is in place before Fuseki ever validates the reference.
resource "azurerm_user_assigned_identity" "fuseki_kv" {
  count               = local.fuseki_auth_configured ? 1 : 0
  name                = "ismd-tool-fuseki-kv-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Fuseki-KV"
    ManagedBy   = "Terraform"
  }
}

# Fuseki Container App for Tool
resource "azurerm_container_app" "fuseki" {
  count                        = var.deploy_fuseki ? 1 : 0
  name                         = "ismd-tool-fuseki-${var.environment}"
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  workload_profile_name = var.workload_profile_name

  dynamic "identity" {
    for_each = local.fuseki_auth_enforced ? [1] : []
    content {
      type         = "UserAssigned"
      identity_ids = [azurerm_user_assigned_identity.fuseki_kv[0].id]
    }
  }

  dynamic "secret" {
    for_each = local.fuseki_auth_enforced ? [1] : []
    content {
      name                = "fuseki-password"
      key_vault_secret_id = var.fuseki_password_kv_secret_id
      identity            = azurerm_user_assigned_identity.fuseki_kv[0].id
    }
  }

  template {
    min_replicas = var.min_replicas
    # Time between SIGTERM and SIGKILL. The supervisor forwards SIGTERM so Fuseki closes the dataset
    # and releases the TDB2 lock; the 30 s default can cut that off. null keeps today's template.
    termination_grace_period_seconds = var.fuseki_lock_handover ? 120 : null
    # LOAD-BEARING — do not scale above 1. This is a data-integrity constraint, not
    # a cost choice. Fuseki stores TDB2 on the Azure Files share mounted below, and
    # TDB2 is strictly single-writer: it guards the dataset with an on-disk lock.
    # A second replica mounting the same share either fails to acquire the lock or,
    # worse, corrupts the dataset — and this holds the tool's actual content, which
    # is NOT in Postgres. Recovering means the clear/reset procedure.
    # Scaling out would require a different store or a real Fuseki HA setup.
    max_replicas = 1

    container {
      name  = "fuseki"
      image = var.fuseki_image
      cpu   = var.fuseki_cpu
      # Defaults 1.0 / 6Gi. Bumped 2 → 4 GiB (2026-05-26) after an OOM-kill restart
      # loop in DEV, 4 → 6 GiB (2026-05-27) after memory_high fired at 3.4 GiB.
      # Cause found 2026-10-07: the image never sets JVM_ARGS, so Jena's
      # fuseki-server script falls back to -Xmx4G (Jena 5.4.0, line 105) and the
      # heap simply grows towards 4 GiB. Set fuseki_jvm_args to cap it instead of
      # raising memory further (DEV does, to fit the Consumption 1:2 ratio).
      memory = var.fuseki_memory

      dynamic "env" {
        for_each = var.fuseki_jvm_args != "" ? [var.fuseki_jvm_args] : []
        content {
          name  = "JVM_ARGS"
          value = env.value
        }
      }

      # Read by docker/fuseki/fuseki-entrypoint.sh in ismd-tool-backend, which writes shiro.ini.
      # FUSEKI_AUTH_REQUIRED makes a missing secret fail closed instead of starting open.
      dynamic "env" {
        for_each = local.fuseki_auth_enforced ? [1] : []
        content {
          name  = "FUSEKI_USERNAME"
          value = var.fuseki_username
        }
      }
      dynamic "env" {
        for_each = local.fuseki_auth_enforced ? [1] : []
        content {
          name        = "FUSEKI_PASSWORD"
          secret_name = "fuseki-password"
        }
      }
      dynamic "env" {
        for_each = local.fuseki_auth_enforced ? [1] : []
        content {
          name  = "FUSEKI_AUTH_REQUIRED"
          value = "true"
        }
      }

      volume_mounts {
        name = "fuseki-data"
        path = "/opt/fuseki/run/databases"
      }

      # Probe target. With fuseki_lock_handover, the image's health endpoint on 3031 answers 200
      # while Fuseki waits for the TDB2 lock or loads, then passes /$/ping through. Without it,
      # Fuseki's own /$/ping. The cold-start budget then lives in the image
      # (FUSEKI_START_WAIT_SECONDS) and the probes below simply never see a failure meanwhile.
      #
      # Generous startup grace so cold-start AzureFile mount + JVM warmup don't
      # cascade into liveness restarts.
      # Note: Container Apps caps failure_count_threshold at 30. Using 60s
      # interval × 30 threshold = 30 min grace, covering the observed ~22 min
      # cold-start gap with margin.
      startup_probe {
        transport               = "HTTP"
        port                    = local.fuseki_probe_port
        path                    = local.fuseki_probe_path
        interval_seconds        = 60
        failure_count_threshold = 30
        timeout                 = 5
      }

      liveness_probe {
        transport        = "HTTP"
        port             = local.fuseki_probe_port
        path             = local.fuseki_probe_path
        interval_seconds = 30
      }

      readiness_probe {
        transport        = "HTTP"
        port             = local.fuseki_probe_port
        path             = local.fuseki_probe_path
        interval_seconds = 10
      }
    }

    volume {
      name         = "fuseki-data"
      storage_type = "AzureFile"
      storage_name = azurerm_container_app_environment_storage.fuseki[0].name
    }
  }

  ingress {
    external_enabled = false
    target_port      = 3030
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Fuseki"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }

  depends_on = [
    azurerm_container_app_environment_storage.fuseki
  ]
}

# Output the URLs for use by the backend
output "postgres_jdbc_url" {
  description = "JDBC URL for PostgreSQL Flexible Server"
  value       = var.deploy_postgres ? "jdbc:postgresql://${var.postgres_fqdn}:5432/${var.postgres_db_name}?sslmode=require" : var.postgres_url
}

output "postgres_fqdn" {
  description = "FQDN of the PostgreSQL Flexible Server"
  value       = var.deploy_postgres ? var.postgres_fqdn : null
}

output "fuseki_internal_url" {
  description = "Internal URL for Fuseki"
  value       = var.deploy_fuseki ? "https://ismd-tool-fuseki-${var.environment}.internal.${var.container_app_environment_default_domain}/ismd-tool-dataset" : var.fuseki_url
}

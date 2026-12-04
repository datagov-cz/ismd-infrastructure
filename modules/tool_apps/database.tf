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

resource "azurerm_storage_share" "fuseki_data" {
  count              = var.deploy_fuseki ? 1 : 0
  name               = "fuseki-data"
  storage_account_id = azurerm_storage_account.fuseki[0].id
  quota              = 5
}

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
}

# Created when the secret id is set but attached only when enforcement is on, so its
# access policy exists before Fuseki validates the reference.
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
    min_replicas                     = var.min_replicas
    termination_grace_period_seconds = 120
    # Do not scale above 1: TDB2 is single-writer (on-disk lock on the Azure Files share),
    # and a second replica fails to lock or corrupts the dataset.
    max_replicas = 1

    container {
      name  = "fuseki"
      image = var.fuseki_image
      cpu   = var.fuseki_cpu
      # Without JVM_ARGS, Jena's fuseki-server falls back to -Xmx4G; set fuseki_jvm_args to cap the heap.
      memory = var.fuseki_memory

      dynamic "env" {
        for_each = var.fuseki_jvm_args != "" ? [var.fuseki_jvm_args] : []
        content {
          name  = "JVM_ARGS"
          value = env.value
        }
      }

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

      # Container Apps caps failure_count_threshold at 30; 60s x 30 = 30 min covers the slow cold start.
      startup_probe {
        transport               = "HTTP"
        port                    = 3031
        path                    = "/"
        interval_seconds        = 60
        failure_count_threshold = 30
        timeout                 = 5
      }

      liveness_probe {
        transport        = "HTTP"
        port             = 3031
        path             = "/"
        interval_seconds = 30
      }

      readiness_probe {
        transport        = "HTTP"
        port             = 3031
        path             = "/"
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

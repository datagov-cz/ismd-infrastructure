locals {
  base_origins = compact([
    var.app_gateway_hostname != "" ? "http://${var.app_gateway_hostname}" : "",
    var.app_gateway_hostname != "" ? "https://${var.app_gateway_hostname}" : "",
    var.app_gateway_public_ip != "" ? "http://${var.app_gateway_public_ip}" : "",
    var.app_gateway_public_ip != "" ? "https://${var.app_gateway_public_ip}" : ""
  ])
  all_origins = concat(local.base_origins, var.additional_cors_origins)
}

# Unlike SystemAssigned, the access policy can be created before the app exists.
resource "azurerm_user_assigned_identity" "backend_kv" {
  name                = "${var.backend_app_name}-kv-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Backend-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app" "backend" {
  name                         = "${var.backend_app_name}-${var.environment}"
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  workload_profile_name = var.workload_profile_name

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.backend_kv.id]
  }

  ingress {
    external_enabled = var.backend_external_enabled
    target_port      = 8080
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
    allow_insecure_connections = true

    dynamic "ip_security_restriction" {
      for_each = var.app_gateway_public_ip != "" ? [var.app_gateway_public_ip] : []
      content {
        name             = "AllowAppGateway"
        ip_address_range = "${ip_security_restriction.value}/32"
        action           = "Allow"
      }
    }
  }

  template {
    min_replicas = var.min_replicas
    max_replicas = 1 # singleton: avoids DB connection pool exhaustion
    container {
      name   = "ismd-tool-backend-${var.environment}"
      image  = "${var.backend_image}:${var.backend_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "CORS_ALLOWED_ORIGINS"
        value = join(",", local.all_origins)
      }
      env {
        name  = "PORT"
        value = "8080"
      }
      env {
        name  = "SPRING_PROFILES_ACTIVE"
        value = var.environment == "prod" ? "production" : var.environment
      }
      env {
        name  = "POSTGRES_URL"
        value = var.deploy_postgres ? "jdbc:postgresql://ismd-tool-postgres-${var.environment}.postgres.database.azure.com:5432/${var.postgres_db_name}?sslmode=require" : var.postgres_url
      }
      env {
        name  = "POSTGRES_USER"
        value = var.backend_db_user
      }
      env {
        name        = "POSTGRES_PASSWORD"
        secret_name = "postgres-password"
      }
      # Hikari pool caps: dev's B1ms allows 50 connections, shared by tool, keycloak and ai.
      env {
        name  = "SPRING_DATASOURCE_HIKARI_MAXIMUM_POOL_SIZE"
        value = "10"
      }
      env {
        name  = "SPRING_DATASOURCE_HIKARI_MINIMUM_IDLE"
        value = "2"
      }
      env {
        name  = "OUTBOX_DONE_RETENTION"
        value = var.outbox_done_retention
      }
      env {
        name  = "FUSEKI_URL"
        value = var.deploy_fuseki ? "https://ismd-tool-fuseki-${var.environment}.internal.${var.container_app_environment_default_domain}/ismd-tool-dataset" : var.fuseki_url
      }
      env {
        name  = "NKD_SPARQL_ENDPOINT"
        value = var.nkd_sparql_endpoint
      }
      env {
        name  = "NKOD_SPARQL_ENDPOINT"
        value = var.nkod_sparql_endpoint
      }
      env {
        name  = "NKOD_SPARQL_CIRCUITBREAKER_COOLDOWNMS"
        value = "300000"
      }
      env {
        name  = "VALIDATION_SERVICE_URL"
        value = "http://${var.validator_backend_app_name}/validujeme"
      }
      dynamic "env" {
        for_each = var.ai_backend_full_app_name != "" ? [1] : []
        content {
          name  = "ISMD_AI_SERVICE_URL"
          value = "http://${var.ai_backend_full_app_name}"
        }
      }
      env {
        name  = "KEYCLOAK_ISSUER_URI"
        value = local.keycloak_issuer_uri
      }
      env {
        name  = "KEYCLOAK_CLIENT_ID"
        value = var.keycloak_client_id
      }
      env {
        name        = "KEYCLOAK_CLIENT_SECRET"
        secret_name = "keycloak-client-secret"
      }
      dynamic "env" {
        for_each = var.esbirka_api_key_kv_secret_id != "" ? [1] : []
        content {
          name        = "ESBIRKA_API_KEY"
          secret_name = "esbirka-api-key"
        }
      }
      # Harmless against an open Fuseki (it answers 401 challenges only): set before fuseki_auth_enforced.
      dynamic "env" {
        for_each = local.fuseki_auth_configured ? [1] : []
        content {
          name  = "FUSEKI_USERNAME"
          value = var.fuseki_username
        }
      }
      dynamic "env" {
        for_each = local.fuseki_auth_configured ? [1] : []
        content {
          name        = "FUSEKI_PASSWORD"
          secret_name = "fuseki-password"
        }
      }
      env {
        name        = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        secret_name = "app-insights-connection-string"
      }
      env {
        name = "JAVA_TOOL_OPTIONS"
        value = join(" ", compact([
          var.enable_app_insights_agent ? "-javaagent:/app/applicationinsights-agent.jar" : "",
          "-XX:MaxRAMPercentage=70",
        ]))
      }
      dynamic "env" {
        for_each = var.enable_app_insights_agent ? [1] : []
        content {
          name  = "APPLICATIONINSIGHTS_ROLE_NAME"
          value = "${var.backend_app_name}-${var.environment}"
        }
      }
      env {
        name  = "MANAGEMENT_ENDPOINT_HEALTH_PROBES_ENABLED"
        value = "true"
      }
      # Liveness and readiness use the probe groups (app state only); the full health
      # endpoint includes the DB check and would fail probes on a slow dependency.
      # Startup uses the full endpoint so a new replica waits for its dependencies.
      liveness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/popisujeme/actuator/health/liveness"
        interval_seconds = var.environment == "dev" ? 30 : 10
        timeout          = 3
      }
      readiness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/popisujeme/actuator/health/readiness"
        interval_seconds = 10
        timeout          = 3
      }
      startup_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/popisujeme/actuator/health"
        # 300s budget: a tighter one kills the still-booting singleton into a restart loop.
        interval_seconds        = 10
        failure_count_threshold = 30
        timeout                 = 5
      }
    }
  }

  secret {
    name                = "postgres-password"
    key_vault_secret_id = var.postgres_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.backend_kv.id
  }

  secret {
    name                = "keycloak-client-secret"
    key_vault_secret_id = var.keycloak_client_secret_kv_secret_id
    identity            = azurerm_user_assigned_identity.backend_kv.id
  }

  dynamic "secret" {
    for_each = var.esbirka_api_key_kv_secret_id != "" ? [1] : []
    content {
      name                = "esbirka-api-key"
      key_vault_secret_id = var.esbirka_api_key_kv_secret_id
      identity            = azurerm_user_assigned_identity.backend_kv.id
    }
  }

  dynamic "secret" {
    for_each = local.fuseki_auth_configured ? [1] : []
    content {
      name                = "fuseki-password"
      key_vault_secret_id = var.fuseki_password_kv_secret_id
      identity            = azurerm_user_assigned_identity.backend_kv.id
    }
  }

  secret {
    name                = "app-insights-connection-string"
    key_vault_secret_id = var.app_insights_kv_secret_id
    identity            = azurerm_user_assigned_identity.backend_kv.id
  }

  tags = {
    Environment = var.environment
    Application = "Tool"
    ManagedBy   = "Terraform"
    Location    = var.location
    SharedRG    = var.shared_resource_group_name
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }
}

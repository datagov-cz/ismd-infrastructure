locals {
  app_name = "${var.backend_app_name}-${var.environment}"

  # The app's JDBC URL has no ssl parameter and Azure Postgres requires TLS.
  datasource_url = "jdbc:postgresql://${var.postgres_fqdn}:5432/${var.postgres_db_name}?sslmode=require"

  ghcr_auth_enabled = var.ghcr_token_kv_secret_id != ""

  # Container Apps rejects an empty secret value, so the secret is only created when a key exists.
  llm_api_key_present = var.llm_api_key_kv_secret_id != ""
}

# A user-assigned identity can be granted KV access before the container app validates its secret ids.
resource "azurerm_user_assigned_identity" "ai_kv" {
  name                = "${local.app_name}-kv"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "AI"
    Component   = "Backend-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app" "backend" {
  name                         = local.app_name
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  workload_profile_name = var.workload_profile_name

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.ai_kv.id]
  }

  ingress {
    external_enabled = false
    target_port      = 8080
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
    allow_insecure_connections = true
  }

  template {
    min_replicas = var.min_replicas
    # Do not scale above 1: suggestion jobs and the daily token budget live in memory, so
    # more replicas break job polling, feedback and the budget cap.
    max_replicas = 1

    container {
      name   = local.app_name
      image  = "${var.backend_image}:${var.backend_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "APP_ENVIRONMENT"
        value = var.app_environment
      }
      dynamic "env" {
        for_each = var.oidc_issuer_uri != "" ? [1] : []
        content {
          name  = "OIDC_ISSUER_URI"
          value = var.oidc_issuer_uri
        }
      }
      dynamic "env" {
        for_each = var.oidc_jwk_set_uri != "" ? [1] : []
        content {
          name  = "OIDC_JWK_SET_URI"
          value = var.oidc_jwk_set_uri
        }
      }

      env {
        name  = "SPRING_DATASOURCE_URL"
        value = local.datasource_url
      }
      env {
        name  = "APP_DB_USER"
        value = var.postgres_user
      }
      env {
        name        = "APP_DB_PASSWORD"
        secret_name = "app-db-password"
      }

      env {
        name  = "APP_LLM_ENABLED"
        value = var.llm_enabled ? "true" : "false"
      }
      env {
        name  = "APP_LLM_PROVIDER"
        value = var.llm_provider
      }
      env {
        name  = "APP_LLM_MODEL"
        value = var.llm_model
      }
      env {
        name  = "APP_LLM_ENDPOINT_URL"
        value = var.llm_endpoint_url
      }
      env {
        name  = "APP_LLM_MAX_TOKENS"
        value = tostring(var.llm_max_tokens)
      }
      env {
        name  = "APP_LLM_TEMPERATURE"
        value = tostring(var.llm_temperature)
      }
      env {
        name  = "APP_LLM_TIMEOUT"
        value = var.llm_timeout
      }
      dynamic "env" {
        for_each = local.llm_api_key_present ? [1] : []
        content {
          name        = "APP_LLM_API_KEY"
          secret_name = "app-llm-api-key"
        }
      }
      dynamic "env" {
        for_each = local.llm_api_key_present ? [] : [1]
        content {
          name  = "APP_LLM_API_KEY"
          value = ""
        }
      }

      env {
        name  = "APP_SPARQL_ENDPOINT_URL"
        value = var.sparql_endpoint_url
      }
      env {
        name  = "APP_TOKENS_MAX_ALLOWED_PER_DAY"
        value = tostring(var.tokens_max_allowed_per_day)
      }

      env {
        name        = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        secret_name = "app-insights-connection-string"
      }

      dynamic "env" {
        for_each = var.enable_app_insights_agent ? [1] : []
        content {
          name  = "JAVA_TOOL_OPTIONS"
          value = "-javaagent:/app/applicationinsights-agent.jar"
        }
      }
      dynamic "env" {
        for_each = var.enable_app_insights_agent ? [1] : []
        content {
          name  = "APPLICATIONINSIGHTS_ROLE_NAME"
          value = local.app_name
        }
      }

      # No Actuator; /v3/api-docs is permitAll in every security config, so it works as a probe.
      liveness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/v3/api-docs"
        interval_seconds = 30
      }
      readiness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/v3/api-docs"
        interval_seconds = 10
      }
      startup_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/v3/api-docs"
        interval_seconds        = 10
        failure_count_threshold = 30
        timeout                 = 5
      }
    }
  }

  dynamic "registry" {
    for_each = local.ghcr_auth_enabled ? [1] : []
    content {
      server               = "ghcr.io"
      username             = var.ghcr_username
      password_secret_name = "ghcr-token"
    }
  }

  dynamic "secret" {
    for_each = var.ghcr_token_kv_secret_id != "" ? [1] : []
    content {
      name                = "ghcr-token"
      key_vault_secret_id = var.ghcr_token_kv_secret_id
      identity            = azurerm_user_assigned_identity.ai_kv.id
    }
  }

  secret {
    name                = "app-db-password"
    key_vault_secret_id = var.postgres_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.ai_kv.id
  }

  dynamic "secret" {
    for_each = var.llm_api_key_kv_secret_id != "" ? [1] : []
    content {
      name                = "app-llm-api-key"
      key_vault_secret_id = var.llm_api_key_kv_secret_id
      identity            = azurerm_user_assigned_identity.ai_kv.id
    }
  }

  secret {
    name                = "app-insights-connection-string"
    key_vault_secret_id = var.app_insights_kv_secret_id
    identity            = azurerm_user_assigned_identity.ai_kv.id
  }

  tags = {
    Environment = var.environment
    Application = "AI"
    ManagedBy   = "Terraform"
    Location    = var.location
  }

  # CI/CD owns the deployed image tag.
  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }

  depends_on = [
    azurerm_postgresql_flexible_server_database.ai
  ]
}

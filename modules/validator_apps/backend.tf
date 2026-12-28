locals {
  base_origins = compact([
    var.app_gateway_hostname != "" ? "http://${var.app_gateway_hostname}" : "",
    var.app_gateway_hostname != "" ? "https://${var.app_gateway_hostname}" : "",
    var.app_gateway_public_ip != "" ? "http://${var.app_gateway_public_ip}" : "",
    var.app_gateway_public_ip != "" ? "https://${var.app_gateway_public_ip}" : ""
  ])
  all_origins = concat(local.base_origins, var.additional_cors_origins)

  # The image ignores the PORT env var; ingress and probes must target the port Tomcat binds.
  backend_port = var.backend_port

  # Bracket keys: rule names contain dashes and Czech characters, which env var names can't express.
  validation_settings_json = jsonencode(merge(
    { "validation.rules.enable-ontology-violation-download" = var.enable_ontology_violation_download },
    { for rule, enabled in var.validation_rules : "validation.rules.enabled[${rule}]" => enabled }
  ))
}

resource "azurerm_user_assigned_identity" "backend_kv" {
  name                = "${var.backend_app_name}-kv-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Validator"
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
    external_enabled = false
    target_port      = local.backend_port
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = var.backend_min_replicas
    container {
      name   = "ismd-validator-backend-${var.environment}"
      image  = "${var.backend_image}:${var.backend_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "CORS_ALLOWED_ORIGINS"
        value = join(",", local.all_origins)
      }
      env {
        name  = "PORT"
        value = tostring(local.backend_port)
      }
      env {
        name  = "SPRING_PROFILES_ACTIVE"
        value = var.spring_profile
      }
      env {
        name  = "SPRING_APPLICATION_JSON"
        value = local.validation_settings_json
      }
      env {
        name  = "CONVERSION_URL_ALLOWED_SOURCES"
        value = join(",", var.url_allowed_sources)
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
          value = "${var.backend_app_name}-${var.environment}"
        }
      }
      dynamic "env" {
        for_each = var.spring_profile == "localhost" ? [] : [1]
        content {
          name  = "SERVER_PORT"
          value = tostring(local.backend_port)
        }
      }
      liveness_probe {
        transport        = "HTTP"
        port             = local.backend_port
        path             = "/validujeme/actuator/health"
        interval_seconds = var.environment == "dev" ? 30 : 10
      }
      readiness_probe {
        transport        = "HTTP"
        port             = local.backend_port
        path             = "/validujeme/actuator/health"
        interval_seconds = 10
      }
      startup_probe {
        transport = "HTTP"
        port      = local.backend_port
        path      = "/validujeme/actuator/health"
        # The 300s budget lets a cold JVM start finish; a tighter one restart-loops it after node maintenance.
        interval_seconds        = 10
        failure_count_threshold = 30
        timeout                 = 5
      }
    }
  }

  secret {
    name                = "app-insights-connection-string"
    key_vault_secret_id = var.backend_app_insights_kv_secret_id
    identity            = azurerm_user_assigned_identity.backend_kv.id
  }

  tags = {
    Environment = var.environment
    Application = "Validator"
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

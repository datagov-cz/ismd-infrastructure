resource "azurerm_user_assigned_identity" "frontend_kv" {
  name                = "${var.frontend_app_name}-kv-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Validator"
    Component   = "Frontend-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app" "frontend" {
  name                         = "${var.frontend_app_name}-${var.environment}"
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  workload_profile_name = var.workload_profile_name

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.frontend_kv.id]
  }

  template {
    min_replicas = var.frontend_min_replicas
    container {
      name   = "ismd-validator-frontend-${var.environment}"
      image  = "${var.frontend_image}:${var.frontend_image_tag}"
      cpu    = 0.5
      memory = "1Gi"
      env {
        name  = "BE_URL"
        value = "http://${azurerm_container_app.backend.name}/validujeme"
      }
      env {
        name  = "SITE_STATUS"
        value = var.site_status
      }
      dynamic "env" {
        for_each = var.frontend_site_preview_secret_kv_secret_id != "" ? [1] : []
        content {
          name        = "SITE_PREVIEW_SECRET"
          secret_name = "site-preview-secret"
        }
      }
      env {
        name        = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        secret_name = "app-insights-connection-string"
      }
      # instrumentation.node.ts is inert until OTEL_SERVICE_NAME is set.
      dynamic "env" {
        for_each = var.enable_frontend_app_insights ? [1] : []
        content {
          name  = "OTEL_SERVICE_NAME"
          value = "${var.frontend_app_name}-${var.environment}"
        }
      }

      liveness_probe {
        transport               = "HTTP"
        port                    = 3000
        path                    = "/validujeme"
        interval_seconds        = 10
        failure_count_threshold = 3
        timeout                 = 5
      }

      readiness_probe {
        transport               = "HTTP"
        port                    = 3000
        path                    = "/validujeme"
        interval_seconds        = 8
        failure_count_threshold = 30
        success_count_threshold = 1
        timeout                 = 5
      }

      startup_probe {
        transport               = "TCP"
        port                    = 3000
        interval_seconds        = 8
        failure_count_threshold = 30
        timeout                 = 3
      }
    }
  }

  dynamic "secret" {
    for_each = var.frontend_site_preview_secret_kv_secret_id != "" ? [1] : []
    content {
      name                = "site-preview-secret"
      key_vault_secret_id = var.frontend_site_preview_secret_kv_secret_id
      identity            = azurerm_user_assigned_identity.frontend_kv.id
    }
  }

  secret {
    name                = "app-insights-connection-string"
    key_vault_secret_id = var.frontend_app_insights_kv_secret_id
    identity            = azurerm_user_assigned_identity.frontend_kv.id
  }

  ingress {
    external_enabled = true
    target_port      = 3000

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

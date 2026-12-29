locals {
  keycloak_jdbc_url = var.deploy_postgres ? "jdbc:postgresql://ismd-tool-postgres-${var.environment}.postgres.database.azure.com:5432/${var.keycloak_db_name}?sslmode=require" : var.keycloak_postgres_url
  keycloak_fqdn     = var.deploy_keycloak ? azurerm_container_app.keycloak[0].ingress[0].fqdn : ""

  # Falling back to app_gateway_hostname would break direct admin console access.
  keycloak_hostname_effective = trimspace(var.keycloak_hostname)

  keycloak_hostname_value = var.keycloak_hostname_as_url && local.keycloak_hostname_effective != "" ? "https://${local.keycloak_hostname_effective}${local.tool_base_path}/auth" : local.keycloak_hostname_effective

  keycloak_issuer_host = local.keycloak_hostname_effective != "" ? local.keycloak_hostname_effective : local.keycloak_fqdn
  keycloak_issuer_uri  = var.keycloak_issuer_uri != "" ? var.keycloak_issuer_uri : (var.deploy_keycloak ? "https://${local.keycloak_issuer_host}${local.tool_base_path}/auth/realms/${var.keycloak_realm}" : "")

  # The keystore password must be non-empty: KV exports the PFX unprotected, but Keycloak
  # cannot use an empty password (Quarkus reads an empty env var as unset), so the init
  # container re-wraps the PFX with it.
  caais_keystore_ready = var.deploy_keycloak && var.caais_client_id != "" && var.caais_p12_kv_secret_id != "" && var.caais_keystore_password_kv_secret_id != ""
  caais_keystore_path  = "/opt/keycloak/conf/caais/caais.p12"

  nia_keystore_ready = var.deploy_keycloak && var.nia_p12_kv_secret_id != "" && var.nia_keystore_password_kv_secret_id != ""
}

resource "azurerm_user_assigned_identity" "keycloak_kv" {
  count               = var.deploy_keycloak ? 1 : 0
  name                = "${var.keycloak_app_name}-kv-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = {
    Environment = var.environment
    Application = "Tool"
    Component   = "Keycloak-KV"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app" "keycloak" {
  count                        = var.deploy_keycloak ? 1 : 0
  name                         = "${var.keycloak_app_name}-${var.environment}"
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"

  workload_profile_name = var.workload_profile_name

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.keycloak_kv[0].id]
  }

  template {
    min_replicas = var.min_replicas
    # Do not scale above 1: no cluster cache is configured, so sessions live in per-replica
    # caches and logins break when a request lands on another replica.
    max_replicas = 1

    container {
      name   = "ismd-tool-keycloak-${var.environment}"
      image  = "${var.keycloak_image}:${var.keycloak_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      args = concat([
        "start",
        "--http-enabled=true",
        "--http-port=8080",
        "--proxy-headers=forwarded"
        ], local.keycloak_hostname_effective == "" ? [] : [
        "--hostname=${local.keycloak_hostname_value}"
        ], local.keycloak_hostname_effective == "" || var.keycloak_hostname_as_url ? [] : [
        "--hostname-admin=${local.keycloak_hostname_effective}"
      ])

      env {
        name  = "KC_DB"
        value = "postgres"
      }
      env {
        name  = "KC_HTTP_PORT"
        value = "8080"
      }
      env {
        name  = "QUARKUS_HTTP_PORT"
        value = "8080"
      }
      env {
        name  = "QUARKUS_HTTP_HOST"
        value = "0.0.0.0"
      }
      env {
        # Strict mode off avoids redirect loops when accessed directly or via App Gateway.
        name  = "KC_HOSTNAME_STRICT"
        value = "false"
      }

      env {
        name  = "KC_HOSTNAME"
        value = local.keycloak_hostname_value
      }
      dynamic "env" {
        for_each = var.keycloak_hostname_as_url ? [] : [1]
        content {
          name  = "KC_HOSTNAME_ADMIN"
          value = local.keycloak_hostname_effective
        }
      }

      env {
        name  = "KC_HTTP_RELATIVE_PATH"
        value = "/popisujeme/auth"
      }
      env {
        name  = "PORT"
        value = "8080"
      }
      env {
        name  = "KC_DB_URL"
        value = local.keycloak_jdbc_url
      }
      env {
        name  = "KC_DB_USERNAME"
        value = var.keycloak_db_user
      }
      env {
        name        = "KC_DB_PASSWORD"
        secret_name = "keycloak-db-password"
      }
      # The default max pool (100) exceeds dev's B1ms limit of 50 connections.
      env {
        name  = "KC_DB_POOL_MAX_CONNECTIONS"
        value = "20"
      }
      env {
        name  = "KC_DB_POOL_INITIAL_SIZE"
        value = "2"
      }
      env {
        name  = "KC_DB_POOL_MIN_SIZE"
        value = "2"
      }
      env {
        name  = "KEYCLOAK_ADMIN"
        value = var.keycloak_admin_user
      }
      env {
        name        = "KEYCLOAK_ADMIN_PASSWORD"
        secret_name = "keycloak-admin-password"
      }
      env {
        name  = "KC_HEALTH_ENABLED"
        value = "true"
      }
      env {
        name  = "KC_SPI_SECURITY_HEADERS_DEFAULT_X_FRAME_OPTIONS"
        value = "SAMEORIGIN"
      }
      env {
        name  = "CAAIS_CLIENT_ID"
        value = var.caais_client_id
      }

      dynamic "env" {
        for_each = local.caais_keystore_ready ? [1] : []
        content {
          name  = "KC_SPI_CONNECTIONS_HTTP_CLIENT_DEFAULT_CLIENT_KEYSTORE"
          value = local.caais_keystore_path
        }
      }
      # Both options need the same password: the p12 has a single password, and Keycloak
      # requires both whenever client-keystore is set.
      dynamic "env" {
        for_each = local.caais_keystore_ready ? toset(["KC_SPI_CONNECTIONS_HTTP_CLIENT_DEFAULT_CLIENT_KEYSTORE_PASSWORD", "KC_SPI_CONNECTIONS_HTTP_CLIENT_DEFAULT_CLIENT_KEY_PASSWORD"]) : toset([])
        content {
          name        = env.value
          secret_name = "caais-keystore-pw"
        }
      }

      dynamic "volume_mounts" {
        for_each = local.caais_keystore_ready ? [1] : []
        content {
          name = "caais-keystore"
          path = "/opt/keycloak/conf/caais"
        }
      }

      dynamic "volume_mounts" {
        for_each = local.nia_keystore_ready ? [1] : []
        content {
          name = "nia-keystore"
          path = "/opt/keycloak/conf/nia"
        }
      }

      env {
        name        = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        secret_name = "app-insights-connection-string"
      }

      liveness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/popisujeme/auth/health/live"
        interval_seconds = 30
      }

      readiness_probe {
        transport        = "HTTP"
        port             = 8080
        path             = "/popisujeme/auth/health/ready"
        interval_seconds = 10
      }

      startup_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/popisujeme/auth/health/ready"
        interval_seconds        = 15
        failure_count_threshold = 30
        timeout                 = 5
      }

    }

    # The Keycloak image has no shell/base64 and Container Apps secrets are text, so an init
    # container decodes the KV secret into a binary PKCS12 on a shared volume.
    dynamic "init_container" {
      for_each = local.caais_keystore_ready ? [1] : []
      content {
        name  = "caais-cert-init"
        image = var.caais_keystore_init_image
        # Omitting cpu/memory makes the provider send cpu '0', which Azure rejects.
        cpu     = 0.25
        memory  = "0.5Gi"
        command = ["/bin/sh", "-c"]
        # World-readable: init runs as root, Keycloak as uid 1000, on an ephemeral EmptyDir.
        args = [
          "set -e; printf '%s' \"$CAAIS_P12_B64\" | tr -d '\\r\\n ' | base64 -d > /caais/raw.p12; openssl pkcs12 -in /caais/raw.p12 -passin pass: -nodes | openssl pkcs12 -export -out /caais/caais.p12 -passout env:CAAIS_KEYSTORE_PW; rm -f /caais/raw.p12; chmod 644 /caais/caais.p12"
        ]

        env {
          name        = "CAAIS_P12_B64"
          secret_name = "caais-p12-b64"
        }

        env {
          name        = "CAAIS_KEYSTORE_PW"
          secret_name = "caais-keystore-pw"
        }

        volume_mounts {
          name = "caais-keystore"
          path = "/caais"
        }
      }
    }

    # Keeps only the private key and pairs it with a self-signed certificate: Keycloak's
    # java-keystore provider PKIX-validates the chain and the leaf alone has no trust anchor.
    # `-name nia` is the alias the realm key provider's keyAlias must match.
    dynamic "init_container" {
      for_each = local.nia_keystore_ready ? [1] : []
      content {
        name    = "nia-cert-init"
        image   = var.caais_keystore_init_image
        cpu     = 0.25
        memory  = "0.5Gi"
        command = ["/bin/sh", "-c"]
        args = [
          "set -e; umask 077; printf '%s' \"$NIA_P12_B64\" | tr -d '\\r\\n ' | base64 -d > /nia/raw.p12; openssl pkcs12 -in /nia/raw.p12 -passin pass: -nocerts -nodes -out /nia/key.pem; openssl req -new -x509 -key /nia/key.pem -subj '/CN=ismd-nia-enc' -days 3650 -out /nia/cert.pem; openssl pkcs12 -export -name nia -inkey /nia/key.pem -in /nia/cert.pem -out /nia/nia.p12 -passout env:NIA_KEYSTORE_PW; rm -f /nia/raw.p12 /nia/key.pem /nia/cert.pem; chmod 644 /nia/nia.p12"
        ]

        env {
          name        = "NIA_P12_B64"
          secret_name = "nia-p12-b64"
        }
        env {
          name        = "NIA_KEYSTORE_PW"
          secret_name = "nia-keystore-pw"
        }

        volume_mounts {
          name = "nia-keystore"
          path = "/nia"
        }
      }
    }

    dynamic "volume" {
      for_each = local.caais_keystore_ready ? [1] : []
      content {
        name         = "caais-keystore"
        storage_type = "EmptyDir"
      }
    }

    dynamic "volume" {
      for_each = local.nia_keystore_ready ? [1] : []
      content {
        name         = "nia-keystore"
        storage_type = "EmptyDir"
      }
    }
  }

  secret {
    name                = "keycloak-admin-password"
    key_vault_secret_id = var.keycloak_admin_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
  }

  secret {
    name                = "keycloak-db-password"
    key_vault_secret_id = var.keycloak_db_password_kv_secret_id
    identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
  }

  secret {
    name                = "app-insights-connection-string"
    key_vault_secret_id = var.keycloak_app_insights_kv_secret_id
    identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
  }

  dynamic "secret" {
    for_each = local.caais_keystore_ready ? [1] : []
    content {
      name                = "caais-p12-b64"
      key_vault_secret_id = var.caais_p12_kv_secret_id
      identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
    }
  }
  dynamic "secret" {
    for_each = local.caais_keystore_ready ? [1] : []
    content {
      name                = "caais-keystore-pw"
      key_vault_secret_id = var.caais_keystore_password_kv_secret_id
      identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
    }
  }

  dynamic "secret" {
    for_each = local.nia_keystore_ready ? [1] : []
    content {
      name                = "nia-p12-b64"
      key_vault_secret_id = var.nia_p12_kv_secret_id
      identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
    }
  }
  dynamic "secret" {
    for_each = local.nia_keystore_ready ? [1] : []
    content {
      name                = "nia-keystore-pw"
      key_vault_secret_id = var.nia_keystore_password_kv_secret_id
      identity            = azurerm_user_assigned_identity.keycloak_kv[0].id
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 8080
    transport                  = "auto"
    allow_insecure_connections = true

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }

    # Must stay external: App Gateway reaches backends over their public FQDN. This
    # allowlist is the only control on the app's public surface.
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
    Application = "Tool"
    Component   = "Keycloak"
    ManagedBy   = "Terraform"
    Location    = var.location
  }

  lifecycle {
    prevent_destroy = true

    ignore_changes = [
      template[0].container[0].image
    ]
  }
}

terraform {
  required_providers {
    keycloak = {
      source = "keycloak/keycloak"
    }
  }
}

resource "keycloak_realm" "ismd" {
  realm             = var.realm_name
  enabled           = var.realm_enabled
  display_name      = var.realm_display_name
  display_name_html = var.realm_display_name_html
  ssl_required      = var.ssl_required

  login_theme = var.login_theme

  dynamic "internationalization" {
    for_each = length(var.supported_locales) > 0 ? [1] : []
    content {
      supported_locales = var.supported_locales
      default_locale    = var.supported_locales[0]
    }
  }

  login_with_email_allowed = var.login_with_email_allowed
  registration_allowed     = var.registration_allowed
  reset_password_allowed   = var.reset_password_allowed
  verify_email             = var.verify_email

  default_signature_algorithm = "RS256"

  sso_session_idle_timeout = var.sso_session_idle_timeout
  sso_session_max_lifespan = var.sso_session_max_lifespan

  dynamic "smtp_server" {
    for_each = var.smtp_enabled ? [1] : []
    content {
      host              = var.smtp_host
      port              = var.smtp_port
      from              = var.smtp_from
      from_display_name = var.smtp_from_display_name
      ssl               = false
      starttls          = var.smtp_starttls

      auth {
        username = var.smtp_username
        password = var.smtp_password
      }
    }
  }

  security_defenses {
    brute_force_detection {
      permanent_lockout                = false
      max_login_failures               = 10
      wait_increment_seconds           = 60
      max_failure_wait_seconds         = 900
      failure_reset_time_seconds       = 43200
      quick_login_check_milli_seconds  = 1000
      minimum_quick_login_wait_seconds = 60
    }
  }

  # Changing the realm name destroys and recreates the realm and drops users.
  lifecycle {
    prevent_destroy = true
  }
}

resource "keycloak_realm_events" "ismd" {
  realm_id = keycloak_realm.ismd.id

  events_enabled    = true
  events_expiration = 2592000

  admin_events_enabled         = true
  admin_events_details_enabled = false

  events_listeners = ["jboss-logging"]
}

resource "keycloak_role" "user" {
  realm_id = keycloak_realm.ismd.id
  name     = "USER"
}

resource "keycloak_role" "admin" {
  realm_id = keycloak_realm.ismd.id
  name     = "ADMIN"
}

# ADMIN is intentionally not a default role; it stays a manual grant.
resource "keycloak_default_roles" "default" {
  realm_id = keycloak_realm.ismd.id
  default_roles = concat(
    [for role in var.extra_default_roles : role if var.account_console_enabled || !startswith(role, "account/")],
    [keycloak_role.user.name],
  )
}

resource "keycloak_openid_client" "ismd_app" {
  realm_id  = keycloak_realm.ismd.id
  client_id = "ismd-app"
  enabled   = true

  access_type                  = "PUBLIC"
  standard_flow_enabled        = true
  direct_access_grants_enabled = false
  implicit_flow_enabled        = false
  service_accounts_enabled     = false

  # Must stay true: without a refresh token next-auth cannot refresh, and sessions die at the access-token lifespan.
  use_refresh_tokens = true

  root_url                        = var.ismd_app_root_url
  base_url                        = var.ismd_app_root_url
  valid_redirect_uris             = concat(var.ismd_app_valid_redirect_uris, var.additional_redirect_uris)
  web_origins                     = concat(var.ismd_app_web_origins, var.additional_web_origins)
  valid_post_logout_redirect_uris = concat(var.ismd_app_post_logout_redirect_uris, var.additional_post_logout_redirect_uris)
}

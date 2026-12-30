module "ismd_realm" {
  source = "../modules/keycloak_realm"

  realm_name              = "ismd"
  realm_display_name      = var.realm_display_name
  realm_display_name_html = var.realm_display_name_html

  login_theme       = var.login_theme
  supported_locales = var.supported_locales

  login_with_email_allowed = true
  registration_allowed     = var.registration_allowed
  reset_password_allowed   = var.reset_password_allowed
  verify_email             = var.verify_email

  ismd_app_root_url                  = var.app_base_url
  ismd_app_valid_redirect_uris       = ["${var.app_base_url}/*"]
  ismd_app_web_origins               = [var.app_origin]
  ismd_app_post_logout_redirect_uris = ["${var.app_base_url}/*"]

  additional_redirect_uris             = [for o in var.local_dev_origins : "${o}/*"]
  additional_web_origins               = var.local_dev_origins
  additional_post_logout_redirect_uris = [for o in var.local_dev_origins : "${o}/*"]

  sso_session_idle_timeout = var.sso_session_idle_timeout
  sso_session_max_lifespan = var.sso_session_max_lifespan

  smtp_enabled  = var.smtp_enabled
  smtp_from     = var.smtp_from
  smtp_username = var.smtp_username
  smtp_password = var.smtp_password

  caais_client_id         = var.caais_client_id
  caais_authorization_url = var.caais_authorization_url
  caais_token_url         = var.caais_token_url
  caais_jwks_url          = var.caais_jwks_url
  caais_user_info_url     = var.caais_user_info_url
  caais_issuer            = var.caais_issuer
  caais_logout_url        = var.caais_logout_url

  enable_nia                  = var.enable_nia
  nia_client_id               = var.nia_client_id
  nia_client_secret           = var.nia_client_secret
  nia_client_auth_method      = var.nia_client_auth_method
  nia_authorization_url       = var.nia_authorization_url
  nia_token_url               = var.nia_token_url
  nia_jwks_url                = var.nia_jwks_url
  nia_user_info_url           = var.nia_user_info_url
  nia_issuer                  = var.nia_issuer
  nia_logout_url              = var.nia_logout_url
  nia_default_scopes          = var.nia_default_scopes
  nia_validate_signature      = var.nia_validate_signature
  manage_user_profile         = var.manage_user_profile
  user_profile_email_required = var.user_profile_email_required
  user_profile_names_required = var.user_profile_names_required
  nia_provider_id             = var.nia_provider_id
  nia_requested_claims        = var.nia_requested_claims
  account_console_enabled     = var.account_console_enabled
  disable_realm_admin_console = var.disable_realm_admin_console
}

# security-admin-console is created by Keycloak with the realm, so Terraform imports it; the UUID differs per environment.
import {
  for_each = var.disable_realm_admin_console ? toset([var.realm_admin_console_client_uuid]) : toset([])
  to       = module.ismd_realm.keycloak_openid_client.security_admin_console[0]
  id       = "ismd/${each.value}"
}

moved {
  from = module.ismd_realm.keycloak_oidc_identity_provider.caais[0]
  to   = module.ismd_realm.keycloak_oidc_identity_provider.caais
}

moved {
  from = module.ismd_realm.keycloak_attribute_importer_identity_provider_mapper.caais_first_name[0]
  to   = module.ismd_realm.keycloak_attribute_importer_identity_provider_mapper.caais_first_name
}

moved {
  from = module.ismd_realm.keycloak_attribute_importer_identity_provider_mapper.caais_last_name[0]
  to   = module.ismd_realm.keycloak_attribute_importer_identity_provider_mapper.caais_last_name
}

moved {
  from = module.ismd_realm.keycloak_user_template_importer_identity_provider_mapper.caais_username[0]
  to   = module.ismd_realm.keycloak_user_template_importer_identity_provider_mapper.caais_username
}

output "ismd_realm_id" {
  value = module.ismd_realm.realm_id
}

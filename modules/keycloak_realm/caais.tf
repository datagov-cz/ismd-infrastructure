# Auth is mTLS: CAAIS matches the client cert on the outbound token call, so client_secret is unused.
# The cert is a server-global outbound keystore on the Keycloak container, not configured here.
# The token endpoint is on a separate mTLS host (cert-...) from authorize/jwks (rest-...).

resource "keycloak_oidc_identity_provider" "caais" {
  realm        = keycloak_realm.ismd.id
  alias        = "caais"
  display_name = "CAAIS (Identita občana)"

  authorization_url = var.caais_authorization_url
  token_url         = var.caais_token_url
  jwks_url          = var.caais_jwks_url
  user_info_url     = var.caais_user_info_url
  issuer            = var.caais_issuer

  # Top-level attribute; the provider rejects it in extra_config.
  logout_url = var.caais_logout_url

  client_id     = var.caais_client_id
  client_secret = ""

  default_scopes = var.caais_default_scopes

  sync_mode = "FORCE"

  # Logout has to reach CAAIS or its session survives and the next login is silently re-authenticated.
  # backchannel_supported = false: CAAIS end_session is a front-channel redirect endpoint, so a backchannel POST silently no-ops.
  # store_token = true: CAAIS requires id_token_hint on end_session, which Keycloak can only send if it kept the id_token.
  backchannel_supported = false
  store_token           = true

  trust_email        = false
  validate_signature = var.caais_validate_signature
  hide_on_login_page = false

  # clientAuthMethod only governs the token-request body; tls_client_auth happens at the transport layer via the outbound keystore.
  # sendClientIdOnLogout: CAAIS end_session returns 500 without a client_id even with a valid id_token_hint.
  extra_config = {
    clientAuthMethod     = "client_secret_post"
    pkceEnabled          = "true"
    pkceMethod           = "S256"
    sendClientIdOnLogout = "true"
  }
}

resource "keycloak_attribute_importer_identity_provider_mapper" "caais_first_name" {
  realm                   = keycloak_realm.ismd.id
  name                    = "caais-given-name"
  identity_provider_alias = keycloak_oidc_identity_provider.caais.alias
  claim_name              = "given_name"
  user_attribute          = "firstName"

  extra_config = {
    syncMode = "INHERIT"
  }
}

resource "keycloak_attribute_importer_identity_provider_mapper" "caais_last_name" {
  realm                   = keycloak_realm.ismd.id
  name                    = "caais-family-name"
  identity_provider_alias = keycloak_oidc_identity_provider.caais.alias
  claim_name              = "family_name"
  user_attribute          = "lastName"

  extra_config = {
    syncMode = "INHERIT"
  }
}

resource "keycloak_user_template_importer_identity_provider_mapper" "caais_username" {
  realm                   = keycloak_realm.ismd.id
  name                    = "caais-username"
  identity_provider_alias = keycloak_oidc_identity_provider.caais.alias
  template                = "$${CLAIM.username}"

  extra_config = {
    syncMode = "INHERIT"
  }
}

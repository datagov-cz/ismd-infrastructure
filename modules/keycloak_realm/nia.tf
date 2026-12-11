# NIA discovery document (non-standard path, no .well-known) is the authority for the endpoints and claims below:
#   https://tnia.identita.gov.cz/fpsts/oidc/openid-configuration (test), https://nia.identita.gov.cz/fpsts/oidc/openid-configuration (prod)
#
# NIA advertises only client_secret_post and issues no client secret; it identifies the SeP by client_id + registered redirect_uri.
# NIA encrypts the id_token (JWE, RSA-OAEP) to the certificate from registration field 12; Keycloak decrypts with the realm's
# active RSA-OAEP key, and a mismatch fails login with "Padding error in decryption".
# The id_token has no "sub" and attributes are only released when the authorize request carries a "claims" parameter, so
# provider_id must be the custom "nia-oidc" broker, and that image must be running before provider_id is switched.

locals {
  nia_claims_json = length(var.nia_requested_claims) == 0 ? "" : jsonencode({
    id_token = { for claim in var.nia_requested_claims : claim => null }
  })
}

resource "keycloak_oidc_identity_provider" "nia" {
  count = var.enable_nia ? 1 : 0

  realm        = keycloak_realm.ismd.id
  alias        = "nia"
  display_name = "Identita občana (NIA)"
  provider_id  = var.nia_provider_id

  authorization_url = var.nia_authorization_url
  token_url         = var.nia_token_url
  jwks_url          = var.nia_jwks_url
  user_info_url     = var.nia_user_info_url
  issuer            = var.nia_issuer

  # NIA userinfo returns {}, which would overwrite the id taken from the id_token with null.
  disable_user_info = true

  # Top-level attribute; the provider rejects it in extra_config.
  logout_url = var.nia_logout_url

  client_id     = var.nia_client_id
  client_secret = var.nia_client_secret

  default_scopes = var.nia_default_scopes

  sync_mode = "FORCE"

  # backchannel_supported = false: NIA endsession is a front-channel redirect endpoint, so a backchannel POST silently no-ops.
  # store_token = false: NIA logout must not get an id_token_hint (see sendIdTokenOnLogout).
  backchannel_supported = false
  store_token           = false

  trust_email        = false
  validate_signature = var.nia_validate_signature
  hide_on_login_page = false

  extra_config = merge({
    clientAuthMethod = var.nia_client_auth_method

    # NIA advertises no code_challenge_methods_supported and ignores code_verifier.
    pkceEnabled = "false"

    # NIA endsession rejects any id_token_hint it cannot read (erc=202), and Keycloak's stored hint is the JWE;
    # client_id alone succeeds.
    sendClientIdOnLogout = "true"
    sendIdTokenOnLogout  = "false"
    },
    # Read by the nia-oidc broker and sent as the authorize "claims" parameter.
    local.nia_claims_json == "" ? {} : { niaClaims = local.nia_claims_json }
  )
}

# NIA claims are eIDAS-style (CurrentGivenName, CurrentFamilyName, PersonIdentifier, ...), not the OIDC given_name/family_name that CAAIS uses.
# Generic custom mappers, not the typed importers: provider 5.7.0 derives the mapper type from provider_id and rejects "nia-oidc".
# Keycloak 24 applies the stock OIDC mapper types on the nia-oidc broker.

resource "keycloak_custom_identity_provider_mapper" "nia_first_name" {
  count = var.enable_nia ? 1 : 0

  realm                    = keycloak_realm.ismd.id
  name                     = "nia-given-name"
  identity_provider_alias  = keycloak_oidc_identity_provider.nia[0].alias
  identity_provider_mapper = "oidc-user-attribute-idp-mapper"

  extra_config = {
    syncMode         = "INHERIT"
    claim            = "CurrentGivenName"
    "user.attribute" = "firstName"
  }
}

resource "keycloak_custom_identity_provider_mapper" "nia_last_name" {
  count = var.enable_nia ? 1 : 0

  realm                    = keycloak_realm.ismd.id
  name                     = "nia-family-name"
  identity_provider_alias  = keycloak_oidc_identity_provider.nia[0].alias
  identity_provider_mapper = "oidc-user-attribute-idp-mapper"

  extra_config = {
    syncMode         = "INHERIT"
    claim            = "CurrentFamilyName"
    "user.attribute" = "lastName"
  }
}

resource "keycloak_custom_identity_provider_mapper" "nia_username" {
  count = var.enable_nia ? 1 : 0

  realm                    = keycloak_realm.ismd.id
  name                     = "nia-username"
  identity_provider_alias  = keycloak_oidc_identity_provider.nia[0].alias
  identity_provider_mapper = "oidc-username-idp-mapper"

  # niaUsername is PersonIdentifier with '/' replaced by '-'; the raw value fails the username-prohibited-characters validator.
  # "| lowercase" is required: Keycloak lowercases usernames, and with username read-only the first-login Review Profile
  # step otherwise loops on the same form with no message.
  extra_config = {
    syncMode = "INHERIT"
    template = "$${CLAIM.niaUsername | lowercase}"
  }
}

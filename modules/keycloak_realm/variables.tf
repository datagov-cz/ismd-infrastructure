variable "realm_name" {
  description = "Realm id/name. Changing this forces realm replacement (drops users) — do not change."
  type        = string
  default     = "ismd"
}

variable "realm_display_name" {
  type    = string
  default = "ismd"
}

variable "realm_display_name_html" {
  description = "Realm display name as HTML, rendered in the login page header. null = unset."
  type        = string
  default     = null
}

variable "login_theme" {
  description = "Login theme. Must exist in the running Keycloak image. null = Keycloak's stock theme."
  type        = string
  default     = null
}

variable "supported_locales" {
  description = "Realm locales; the first is the default. [] = internationalization off."
  type        = list(string)
  default     = []
}

variable "realm_enabled" {
  type    = bool
  default = true
}

variable "ssl_required" {
  description = "Keycloak ssl_required: 'external' (default), 'all', or 'none'."
  type        = string
  default     = "external"
}

variable "sso_session_idle_timeout" {
  description = "SSO session idle timeout (Go duration, e.g. '10h'). How long with no activity before the session dies."
  type        = string
  default     = "10h"
}

variable "sso_session_max_lifespan" {
  description = "SSO session max lifespan (Go duration, e.g. '10h'). Hard ceiling regardless of activity; after this the user must re-authenticate."
  type        = string
  default     = "10h"
}

variable "login_with_email_allowed" {
  type    = bool
  default = true
}

variable "registration_allowed" {
  description = "Self-registration. Access is gated by account provisioning, not open sign-up."
  type        = bool
  default     = false
}

variable "reset_password_allowed" {
  description = "Forgot-password flow. Requires working SMTP."
  type        = bool
  default     = false
}

variable "verify_email" {
  description = "Email verification on account actions. Requires working SMTP."
  type        = bool
  default     = false
}

variable "extra_default_roles" {
  description = "Roles auto-assigned to every new user, on top of the USER role this module always appends. keycloak_default_roles reconciles the whole composite, so any built-in default omitted here is removed."
  type        = list(string)
  default = [
    "offline_access",
    "uma_authorization",
    "account/view-profile",
    "account/manage-account",
  ]
}

variable "ismd_app_root_url" {
  description = "Root/base URL of the app, e.g. https://oha03.dia.gov.cz/popisujeme"
  type        = string
}

variable "ismd_app_valid_redirect_uris" {
  type = list(string)
}

variable "ismd_app_web_origins" {
  description = "CORS web origins for the public client. Avoid '*' — list explicit origins."
  type        = list(string)
}

variable "ismd_app_post_logout_redirect_uris" {
  type    = list(string)
  default = []
}

variable "additional_redirect_uris" {
  description = "Extra valid redirect URIs (e.g. http://localhost:3000/*). Keep empty wherever localhost must not be trusted."
  type        = list(string)
  default     = []
}

variable "additional_web_origins" {
  description = "Extra CORS web origins (e.g. http://localhost:3000). Keep empty wherever localhost must not be trusted."
  type        = list(string)
  default     = []
}

variable "additional_post_logout_redirect_uris" {
  description = "Extra post-logout redirect URIs (e.g. http://localhost:3000/*). Keep empty wherever localhost must not be trusted."
  type        = list(string)
  default     = []
}

variable "caais_client_id" {
  description = "CAAIS-issued Relying Party (AIS) identifier. Not a secret."
  type        = string
  default     = ""
}

variable "caais_authorization_url" {
  description = "CAAIS authorization endpoint (rest- host), e.g. https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/authorize"
  type        = string
  default     = ""
}

variable "caais_token_url" {
  description = "CAAIS token endpoint — SEPARATE mTLS host (cert-), e.g. https://cert-openidconnectapi.caais-test-ext.gov.cz/oauth2/token"
  type        = string
  default     = ""
}

variable "caais_jwks_url" {
  description = "CAAIS JWKS endpoint (rest- host), e.g. https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/jwks"
  type        = string
  default     = ""
}

variable "caais_user_info_url" {
  description = "CAAIS userinfo endpoint if used; leave empty to rely on id_token claims."
  type        = string
  default     = ""
}

variable "caais_issuer" {
  description = "CAAIS issuer (iss) for token validation, from .well-known/openid-configuration. Empty = skip issuer validation."
  type        = string
  default     = ""
}

variable "caais_logout_url" {
  description = "CAAIS end_session endpoint (rest- host), e.g. https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/end_session. Lets Keycloak propagate logout to CAAIS. Empty = no IdP logout URL."
  type        = string
  default     = ""
}

variable "caais_default_scopes" {
  description = "Scopes requested from CAAIS."
  type        = string
  default     = "openid profile"
}

variable "caais_validate_signature" {
  description = "Validate CAAIS id_token signatures against jwks_url. Requires caais_jwks_url set."
  type        = bool
  default     = true
}

variable "enable_nia" {
  description = "Render the NIA identity provider + claim mappers. Requires nia_client_id."
  type        = bool
  default     = false
}

variable "nia_client_id" {
  description = "The 'Unikátní URL' registered with NIA — NIA uses it as the OIDC client_id. Must match the registration exactly. Not a secret. Required when enable_nia = true."
  type        = string
  default     = ""
}

variable "nia_client_secret" {
  description = "Client secret for the NIA token endpoint. Leave empty: NIA issues none. If one is ever issued, supply via TF_VAR_nia_client_secret, never in tfvars."
  type        = string
  default     = ""
  sensitive   = true
}

variable "nia_client_auth_method" {
  description = "Keycloak clientAuthMethod for the NIA token request body. client_secret_post is the only value NIA's discovery document advertises."
  type        = string
  default     = "client_secret_post"
}

variable "nia_authorization_url" {
  description = "NIA authorize endpoint, e.g. https://tnia.identita.gov.cz/fpsts/oidc/authorize (test) or https://nia.identita.gov.cz/fpsts/oidc/authorize (prod)."
  type        = string
  default     = ""
}

variable "nia_token_url" {
  description = "NIA token endpoint, e.g. https://tnia.identita.gov.cz/fpsts/oidc/token. Same host as authorize; there is no separate mTLS host."
  type        = string
  default     = ""
}

variable "nia_jwks_url" {
  description = "NIA JWKS endpoint, e.g. https://tnia.identita.gov.cz/FPSTS/oidc/openid-configuration-jwks, from the discovery document. Keys are RS256."
  type        = string
  default     = ""
}

variable "nia_user_info_url" {
  description = "NIA userinfo endpoint, e.g. https://tnia.identita.gov.cz/FPSTS/oidc/userinfo. Empty to rely on id_token claims."
  type        = string
  default     = ""
}

variable "nia_issuer" {
  description = "NIA issuer (iss). It is the URN 'urn:microsoft:cgg2010:fpsts', not a URL, and identical on test and prod. Empty = skip issuer validation."
  type        = string
  default     = ""
}

variable "nia_logout_url" {
  description = "NIA endsession endpoint, e.g. https://tnia.identita.gov.cz/fpsts/oidc/endsession. Lets Keycloak propagate logout to NIA; NIA uses SSO across all service providers, so without it the session survives our logout."
  type        = string
  default     = ""
}

variable "nia_default_scopes" {
  description = "Scopes requested from NIA. 'profile' is not in NIA's scopes_supported. Supported: openid, forceauthn, publicsector, privatesector, ispassive, and the LoA scopes loalow/loasubstantial/loahigh/loamin/loamax/loabetter/loaexact."
  type        = string
  default     = "openid"
}

variable "nia_validate_signature" {
  description = "Validate NIA id_token signatures against nia_jwks_url. NIA publishes a JWKS endpoint and signs with RS256."
  type        = bool
  default     = true
}

variable "manage_user_profile" {
  description = "Manage the realm's declarative user profile from Terraform (user_profile.tf). Off = Keycloak's default profile, which requires email."
  type        = bool
  default     = false
}

variable "user_profile_email_required" {
  description = "Require email in the user profile. Neither CAAIS nor NIA supplies one, so requiring it stops every new federated user on an 'Update Account Information' page."
  type        = bool
  default     = false
}

variable "user_profile_names_required" {
  description = "Require first and last name in the user profile. NIA releases names only with the citizen's consent, and the application does not need them."
  type        = bool
  default     = false
}

variable "account_console_enabled" {
  description = "Keep the account client roles (account/*) in the default roles. Off strips them from extra_default_roles, closing /realms/<realm>/account to every user who does not hold them directly."
  type        = bool
  default     = true
}

variable "disable_realm_admin_console" {
  description = "Manage the realm's built-in security-admin-console client and set it disabled. The client must be imported into state first."
  type        = bool
  default     = false
}

variable "nia_provider_id" {
  description = "Keycloak identity-provider type for NIA. \"nia-oidc\" is the custom broker from the ismd-tool-keycloak image (fills the missing sub from PersonIdentifier, sends claims); the stock \"oidc\" cannot complete a NIA login."
  type        = string
  default     = "oidc"
}

variable "nia_requested_claims" {
  description = "eIDAS attributes requested from NIA on every login (sent as the claims parameter by nia-oidc). PersonIdentifier is required; it becomes the brokered user id."
  type        = list(string)
  default     = []
}

variable "smtp_enabled" {
  description = "Render the realm smtp_server block. Requires ACS SMTP username/password."
  type        = bool
  default     = false
}

variable "smtp_host" {
  type    = string
  default = "smtp.azurecomm.net"
}

variable "smtp_port" {
  type    = string
  default = "587"
}

variable "smtp_from" {
  description = "Sender address, e.g. an ACS managed-domain address (DoNotReply@<guid>.azurecomm.net)."
  type        = string
  default     = ""
}

variable "smtp_from_display_name" {
  type    = string
  default = "DIA – Digitální informační agentura"
}

variable "smtp_starttls" {
  type    = bool
  default = true
}

variable "smtp_username" {
  type      = string
  default   = ""
  sensitive = true
}

variable "smtp_password" {
  type      = string
  default   = ""
  sensitive = true
}

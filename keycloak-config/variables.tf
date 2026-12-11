variable "keycloak_url" {
  description = "Base URL of the running Keycloak, e.g. https://oha03.dia.gov.cz"
  type        = string
}

variable "tool_keycloak_admin_user" {
  description = "Master-realm admin user (KEYCLOAK_ADMIN on the container)."
  type        = string
  default     = "admin"
}

variable "tool_keycloak_admin_password" {
  description = "Master-realm admin password (KEYCLOAK_ADMIN_PASSWORD). Supplied via TF_VAR_tool_keycloak_admin_password in .env.<env>; never in committed tfvars."
  type        = string
  sensitive   = true
}

variable "app_base_url" {
  description = "Public app base URL incl. basePath, e.g. https://oha03.dia.gov.cz/popisujeme"
  type        = string
}

variable "app_origin" {
  description = "CORS origin for the client (scheme+host, no path), e.g. https://oha03.dia.gov.cz"
  type        = string
}

variable "realm_display_name" {
  description = "Realm display name."
  type        = string
}

variable "realm_display_name_html" {
  description = "Realm display name as HTML, rendered in the login page header."
  type        = string
}

variable "login_theme" {
  description = "Login theme. Must exist in the running Keycloak image."
  type        = string
}

variable "supported_locales" {
  description = "Realm locales; the first is the default."
  type        = list(string)
}

variable "local_dev_origins" {
  description = "Extra origins allowed on the ismd-app client, e.g. [\"http://localhost:3000\"]. Each becomes a redirect URI (<origin>/*), a web origin, and a post-logout URI. Keep empty wherever localhost must not be trusted."
  type        = list(string)
  default     = []
}

variable "registration_allowed" {
  type    = bool
  default = false
}

variable "reset_password_allowed" {
  type    = bool
  default = false
}

variable "verify_email" {
  type    = bool
  default = false
}

variable "sso_session_idle_timeout" {
  description = "SSO session idle timeout (Go duration). How long with no activity before the session dies."
  type        = string
  default     = "10h"
}

variable "sso_session_max_lifespan" {
  description = "SSO session max lifespan (Go duration). Hard ceiling regardless of activity."
  type        = string
  default     = "10h"
}

variable "caais_client_id" {
  description = "CAAIS-issued AIS/client identifier (not a secret)."
  type        = string
  default     = ""
}

variable "caais_authorization_url" {
  description = "CAAIS authorize endpoint (rest- host)."
  type        = string
  default     = ""
}

variable "caais_token_url" {
  description = "CAAIS token endpoint (cert- mTLS host)."
  type        = string
  default     = ""
}

variable "caais_jwks_url" {
  description = "CAAIS JWKS endpoint (rest- host)."
  type        = string
  default     = ""
}

variable "caais_user_info_url" {
  description = "CAAIS userinfo endpoint; empty to rely on id_token claims."
  type        = string
  default     = ""
}

variable "caais_issuer" {
  description = "CAAIS issuer (iss) from .well-known; empty to skip issuer validation."
  type        = string
  default     = ""
}

variable "caais_logout_url" {
  description = "CAAIS end_session endpoint (rest- host) for Keycloak->CAAIS logout propagation."
  type        = string
  default     = ""
}

variable "enable_nia" {
  description = "Render the NIA identity provider in the realm. Requires nia_client_id (the registered 'Unikátní URL')."
  type        = bool
  default     = false
}

variable "nia_client_id" {
  description = "The registered 'Unikátní URL' — NIA uses it as the OIDC client_id. Must match the registration exactly."
  type        = string
  default     = ""
}

variable "nia_client_secret" {
  description = "Client secret for the NIA token endpoint. Leave empty — NIA issues none. If one is ever issued, supply via TF_VAR_nia_client_secret — never commit."
  type        = string
  default     = ""
  sensitive   = true
}

variable "nia_client_auth_method" {
  description = "Keycloak clientAuthMethod for the NIA token request body."
  type        = string
  default     = "client_secret_post"
}

variable "nia_authorization_url" {
  description = "NIA authorize endpoint."
  type        = string
  default     = ""
}

variable "nia_token_url" {
  description = "NIA token endpoint (same host as authorize)."
  type        = string
  default     = ""
}

variable "nia_jwks_url" {
  description = "NIA JWKS endpoint (from the discovery document, not the handbook)."
  type        = string
  default     = ""
}

variable "nia_user_info_url" {
  description = "NIA userinfo endpoint; empty to rely on id_token claims."
  type        = string
  default     = ""
}

variable "nia_issuer" {
  description = "NIA issuer (iss) — the URN urn:microsoft:cgg2010:fpsts, identical on test and prod. Empty to skip issuer validation."
  type        = string
  default     = ""
}

variable "nia_logout_url" {
  description = "NIA endsession endpoint for Keycloak->NIA logout propagation."
  type        = string
  default     = ""
}

variable "nia_default_scopes" {
  description = "Scopes requested from NIA. 'profile' is not supported by NIA."
  type        = string
  default     = "openid"
}

variable "nia_validate_signature" {
  description = "Validate NIA id_token signatures against nia_jwks_url."
  type        = bool
  default     = true
}

variable "manage_user_profile" {
  description = "Manage the realm user profile from Terraform. Off = Keycloak default (email required)."
  type        = bool
  default     = false
}

variable "user_profile_email_required" {
  description = "Require email in the user profile. CAAIS and NIA supply none."
  type        = bool
  default     = false
}

variable "user_profile_names_required" {
  description = "Require first and last name in the user profile. NIA releases names only with consent; the app does not need them."
  type        = bool
  default     = false
}

variable "account_console_enabled" {
  description = "Give every realm user Keycloak's account console (account/view-profile, account/manage-account via the default roles). Off = only users granted those roles by hand."
  type        = bool
  default     = true
}

variable "disable_realm_admin_console" {
  description = "Disable the ismd realm's own security-admin-console client (/admin/ismd/console). No ismd user holds realm-management roles; admins use the master console. Imported, not created: see main.tf."
  type        = bool
  default     = false
}

variable "realm_admin_console_client_uuid" {
  description = "UUID of the ismd realm's security-admin-console client, for the import in main.tf. Differs per environment; only read when disable_realm_admin_console = true."
  type        = string
  default     = ""
}

variable "nia_provider_id" {
  description = "Identity-provider type for NIA: \"nia-oidc\" (custom broker in the ismd-tool-keycloak image) or the stock \"oidc\"."
  type        = string
  default     = "oidc"
}

variable "nia_requested_claims" {
  description = "eIDAS attributes requested from NIA on every login. Must include PersonIdentifier."
  type        = list(string)
  default     = []
}

variable "smtp_enabled" {
  type    = bool
  default = false
}

variable "smtp_from" {
  type    = string
  default = ""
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

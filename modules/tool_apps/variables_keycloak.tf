variable "deploy_keycloak" {
  description = "Whether to deploy Keycloak as part of tool apps"
  type        = bool
  default     = true
}

variable "keycloak_image" {
  description = "Base container image URL for Keycloak (without tag)"
  type        = string
  default     = "quay.io/keycloak/keycloak"
}

variable "keycloak_image_tag" {
  description = "Tag for the Keycloak container image"
  type        = string
  default     = "24.0.2"
}

variable "keycloak_app_name" {
  description = "Name of the Keycloak container app"
  type        = string
  default     = "ismd-tool-keycloak"
}

variable "keycloak_admin_user" {
  description = "Keycloak admin username"
  type        = string
  default     = "admin"
}

variable "keycloak_hostname" {
  description = "Optional Keycloak hostname for admin and public endpoints"
  type        = string
  default     = ""
}

variable "keycloak_realm" {
  description = "Keycloak realm used by tool frontend/backend"
  type        = string
  default     = "ismd"
}

variable "keycloak_issuer_uri" {
  description = "Optional explicit issuer URI. If empty, issuer is derived from deployed Keycloak and realm."
  type        = string
  default     = ""
}

variable "keycloak_client_id" {
  description = "OIDC client ID used by tool frontend/backend"
  type        = string
  default     = "ismd-app"
}

variable "keycloak_idp_hint" {
  description = "Keycloak IdP alias to redirect straight to (e.g. \"caais\"), skipping the Keycloak login page. Empty shows the Keycloak page."
  type        = string
  default     = ""
}

variable "keycloak_acr_values" {
  description = "Level of Assurance requested on the authorization request (e.g. \"loalow\"). Forwarded by Keycloak to the upstream IdP. Empty sends nothing."
  type        = string
  default     = ""
}

variable "keycloak_nia_enabled" {
  description = "Show the NIA login button in the tool frontend. Flip together with enable_nia in keycloak-config."
  type        = bool
  default     = false
}

variable "caais_client_id" {
  description = "CAAIS client ID configured in Keycloak"
  type        = string
  default     = ""
}

variable "caais_p12_kv_secret_id" {
  description = "Key Vault secret id (versionless) yielding the base64 CAAIS client PKCS12, normally the auto-exposed secret of the CAAIS KV Certificate object in ismd-kv-<env>. Empty = mTLS keystore not wired."
  type        = string
  default     = ""
}

variable "caais_keystore_password_kv_secret_id" {
  description = "Key Vault secret id for the CAAIS PKCS12 password. Must be non-empty: Keycloak cannot open the keystore with an empty password."
  type        = string
  default     = ""
}

variable "caais_keystore_init_image" {
  description = "Image for the init container that decodes the KV PFX and re-wraps it with a password. Needs a shell, base64 and openssl."
  type        = string
  default     = "mcr.microsoft.com/azure-cli:latest"
}

variable "nia_p12_kv_secret_id" {
  description = "Versionless KV secret id yielding the base64 PKCS12 whose certificate was uploaded to NIA's SeP registration (field 12). NIA encrypts the id_token to it. Empty = NIA keystore not rendered."
  type        = string
  default     = ""
}

variable "nia_keystore_password_kv_secret_id" {
  description = "Versionless KV secret id for the password the NIA p12 is re-wrapped with. keycloak-config opens the keystore with the same value."
  type        = string
  default     = ""
}

variable "keycloak_db_name" {
  description = "Database name used by Keycloak"
  type        = string
  default     = "keycloak_db"
}

variable "keycloak_postgres_url" {
  description = "External JDBC URL for Keycloak database when deploy_postgres=false"
  type        = string
  default     = ""
}

variable "keycloak_db_user" {
  description = "Dedicated Postgres LOGIN role for Keycloak (e.g. ismd_keycloak_app). The keycloak-db-password secret holds that role's password."
  type        = string
}

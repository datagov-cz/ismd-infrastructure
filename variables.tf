variable "location" {
  description = "The Azure region to deploy to"
  type        = string
  default     = "germanywestcentral"
}

variable "frontend_image" {
  description = "Base container image URL for the frontend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-validator-frontend-dev"
}

variable "frontend_image_tag" {
  description = "Tag for the frontend container image"
  type        = string
  default     = "latest"
}

variable "backend_image" {
  description = "Base container image URL for the backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-validator-backend-dev"
}

variable "backend_image_tag" {
  description = "Tag for the backend container image"
  type        = string
  default     = "latest"
}

variable "backend_port" {
  description = "Port the backend Tomcat binds to; must match the running image's Spring server.port."
  type        = number
  default     = 8082
}

variable "shared_resource_group_name" {
  description = "Name of the shared resource group"
  type        = string
  default     = "ismd-shared-tfstate"
}

variable "validator_resource_group_name" {
  description = "Name of the validator resource group"
  type        = string
}

variable "tool_resource_group_name" {
  description = "Name of the tool resource group"
  type        = string
}

variable "keyvault_operator_object_ids" {
  description = "Entra object ids granted data-plane secret management on the per-env Key Vaults."
  type        = list(string)
  default     = []
}

variable "tool_frontend_image" {
  description = "Base container image URL for the tool frontend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-frontend-dev"
}

variable "tool_frontend_image_tag" {
  description = "Tag for the tool frontend container image"
  type        = string
  default     = "latest"
}

variable "tool_backend_image" {
  description = "Base container image URL for the tool backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-backend-dev"
}

variable "tool_backend_image_tag" {
  description = "Tag for the tool backend container image"
  type        = string
  default     = "latest"
}

variable "tool_frontend_app_name" {
  description = "Base name of the tool frontend container app (without environment suffix)"
  type        = string
  default     = "ismd-tool-frontend"
}

variable "tool_backend_app_name" {
  description = "Base name of the tool backend container app (without environment suffix)"
  type        = string
  default     = "ismd-tool-backend"
}

variable "admin_allowed_ips" {
  description = "Operator/admin public IP(s) allowed direct access to the Tool Postgres server."
  type        = list(string)
  default     = []
}

variable "tool_postgres_url" {
  description = "JDBC URL for Tool PostgreSQL"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_postgres_password" {
  description = "Tool PostgreSQL password"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_fuseki_url" {
  description = "URL for Tool Fuseki"
  type        = string
  default     = ""
}

variable "tool_base_path" {
  description = "Optional base path prefix for tool app routes (e.g. /popisujeme). Use empty string for root deployment."
  type        = string
  default     = "/popisujeme"
}

variable "tool_deploy_keycloak" {
  description = "Whether to deploy Keycloak in tool apps"
  type        = bool
  default     = true
}

variable "tool_keycloak_image" {
  description = "Base image for Keycloak container app"
  type        = string
  default     = "quay.io/keycloak/keycloak"
}

variable "tool_keycloak_image_tag" {
  description = "Tag for Keycloak container app image"
  type        = string
  default     = "24.0.2"
}

variable "tool_keycloak_app_name" {
  description = "Base name for Keycloak container app"
  type        = string
  default     = "ismd-tool-keycloak"
}

variable "tool_keycloak_admin_user" {
  description = "Keycloak admin username"
  type        = string
  default     = "admin"
}

variable "tool_keycloak_hostname" {
  description = "Optional Keycloak hostname for admin and public endpoints"
  type        = string
  default     = ""
}

variable "tool_keycloak_realm" {
  description = "Keycloak realm used by tool apps"
  type        = string
  default     = "ismd"
}

variable "tool_keycloak_issuer_uri" {
  description = "Optional explicit Keycloak issuer URI override"
  type        = string
  default     = ""
}

variable "tool_keycloak_client_id" {
  description = "OIDC client ID used by tool apps"
  type        = string
  default     = "ismd-app"
}

variable "tool_keycloak_idp_hint" {
  description = "Keycloak IdP alias to redirect straight to (e.g. \"caais\"), skipping the Keycloak login page. Empty shows the Keycloak page."
  type        = string
  default     = ""
}

variable "tool_keycloak_acr_values" {
  description = "Level of Assurance requested on the authorization request (e.g. \"loalow\"). Forwarded by Keycloak to the upstream IdP. Empty sends nothing."
  type        = string
  default     = ""
}

variable "tool_keycloak_nia_enabled" {
  description = "Show the NIA login button in the tool frontend. Flip together with enable_nia in keycloak-config — a button without the IdP is a Keycloak error page."
  type        = bool
  default     = false
}

variable "tool_caais_client_id" {
  description = "CAAIS client ID configured in Keycloak"
  type        = string
  default     = ""
}

variable "tool_caais_p12_kv_secret_id" {
  description = "Versionless KV secret id yielding the base64 CAAIS client PKCS12 (the CAAIS certificate's auto-exposed secret)."
  type        = string
  default     = ""
}

# Keycloak cannot use an empty keystore password, so a real one is required.
variable "tool_caais_keystore_password_kv_secret_id" {
  description = "Versionless KV secret id for the password the CAAIS p12 is re-wrapped with."
  type        = string
  default     = ""
}

variable "tool_nia_p12_kv_secret_id" {
  description = "Versionless KV secret id yielding the base64 PKCS12 of the certificate registered with NIA (field 12)."
  type        = string
  default     = ""
}

variable "tool_nia_keystore_password_kv_secret_id" {
  description = "Versionless KV secret id for the password the NIA p12 is re-wrapped with."
  type        = string
  default     = ""
}


variable "tool_nkd_sparql_endpoint" {
  description = "NKD SPARQL endpoint the tool backend queries (NKD_SPARQL_ENDPOINT). Empty falls back to the image default. Keep the path segment percent-encoded (slovn%C3%ADky)."
  type        = string
  default     = ""
}

variable "tool_nkod_sparql_endpoint" {
  description = "NKOD catalogue SPARQL endpoint the tool backend queries (NKOD_SPARQL_ENDPOINT). Not the NKD vocabulary endpoint."
  type        = string
  default     = ""
}

variable "tool_app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the tool backend's app-insights connection string."
  type        = string
  default     = ""
}

variable "tool_postgres_password_kv_secret_id" {
  description = "Versionless KV secret id for the tool backend's postgres password."
  type        = string
  default     = ""
}

variable "tool_backend_db_user" {
  description = "Dedicated Postgres LOGIN role for the tool backend (e.g. ismd_tool_app)."
  type        = string
}

variable "tool_keycloak_db_user" {
  description = "Dedicated Postgres LOGIN role for Keycloak (e.g. ismd_keycloak_app)."
  type        = string
}

variable "tool_keycloak_client_secret_kv_secret_id" {
  description = "Versionless KV secret id for the tool backend's keycloak client secret."
  type        = string
  default     = ""
}

variable "tool_esbirka_api_key_kv_secret_id" {
  description = "Versionless KV secret id for the shared e-Sbirka REST API key in ismd-kv-global. Empty leaves ESBIRKA_API_KEY unset."
  type        = string
  default     = ""
}

variable "tool_fuseki_password_kv_secret_id" {
  description = "Versionless KV secret id of the Fuseki basic-auth password in the per-env vault. Empty = open Fuseki, no backend credentials."
  type        = string
  default     = ""
}

variable "tool_fuseki_auth_enforced" {
  description = "Fuseki enforces the login (needs tool_fuseki_password_kv_secret_id, backend deployed with it first). Creates a Fuseki revision."
  type        = bool
  default     = false
}

variable "tool_frontend_app_insights_kv_secret_id" {
  description = "KV secret id for the tool frontend's app-insights connection string."
  type        = string
  default     = ""
}

variable "tool_frontend_nextauth_secret_kv_secret_id" {
  description = "KV secret id for the tool frontend's NextAuth secret."
  type        = string
  default     = ""
}

variable "tool_frontend_keycloak_client_secret_kv_secret_id" {
  description = "KV secret id for the tool frontend's keycloak client secret."
  type        = string
  default     = ""
}

variable "tool_frontend_site_preview_secret_kv_secret_id" {
  description = "KV secret id for the tool frontend's site-preview secret."
  type        = string
  default     = ""
}

variable "validator_backend_app_insights_kv_secret_id" {
  description = "KV secret id for the validator backend's app-insights connection string."
  type        = string
  default     = ""
}

variable "validator_frontend_app_insights_kv_secret_id" {
  description = "KV secret id for the validator frontend's app-insights connection string."
  type        = string
  default     = ""
}

variable "validator_frontend_site_preview_secret_kv_secret_id" {
  description = "KV secret id for the validator frontend's site-preview secret."
  type        = string
  default     = ""
}

variable "tool_keycloak_admin_password_kv_secret_id" {
  description = "KV secret id for the keycloak admin password."
  type        = string
  default     = ""
}

variable "tool_keycloak_db_password_kv_secret_id" {
  description = "KV secret id for the keycloak DB password."
  type        = string
  default     = ""
}

variable "tool_keycloak_app_insights_kv_secret_id" {
  description = "KV secret id for the keycloak container's app-insights connection string."
  type        = string
  default     = ""
}

variable "frontend_app_name" {
  description = "Base name of the frontend container app (without environment suffix)"
  type        = string
  default     = "ismd-validator-frontend"
}

variable "backend_app_name" {
  description = "Base name of the backend container app (without environment suffix)"
  type        = string
  default     = "ismd-validator-backend"
}

variable "additional_cors_origins" {
  description = "List of additional CORS origins to allow"
  type        = list(string)
  default     = []
}

variable "app_gateway_hostname" {
  description = "Hostname of the environment, used for CORS origins"
  type        = string
  default     = ""
}

variable "deploy_tool_apps" {
  description = "Whether to deploy Tool apps (set to false to deploy only Validator)"
  type        = bool
  default     = true
}

variable "deploy_ai_apps" {
  description = "Whether to deploy the AI apps (ismd-ai). Requires deploy_tool_apps."
  type        = bool
  default     = false
}

variable "ai_resource_group_name" {
  description = "Resource group for the AI container app"
  type        = string
  default     = "ismd-ai-dev"
}

variable "ai_backend_app_name" {
  description = "Base name of the AI backend container app"
  type        = string
  default     = "ismd-ai"
}

variable "ai_backend_image" {
  description = "Base container image URL for the AI backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-ai-dev"
}

variable "ai_backend_image_tag" {
  description = "Tag for the AI backend container image"
  type        = string
  default     = "latest"
}

variable "ai_app_environment" {
  description = "AI app environment mode: 'development' disables OIDC and returns mock suggestions; 'production' requires Keycloak JWTs and calls the LLM."
  type        = string
  default     = "development"
}

variable "ai_tokens_max_allowed_per_day" {
  description = "Daily output-token budget per user in the AI service. Raise deliberately."
  type        = number
  default     = 1000
}

variable "ai_llm_enabled" {
  description = "Enable LLM calls in the AI service; requires the API key secret."
  type        = bool
  default     = false
}

variable "ai_llm_provider" {
  description = "LLM provider: OPENAI | AZURE_OPENAI | OPENAI_COMPATIBLE | ANTHROPIC | GOOGLE | MISTRAL | COHERE | OLLAMA"
  type        = string
  default     = "OPENAI"
}

variable "ai_llm_endpoint_url" {
  description = "LLM endpoint URL; selects which AI host this env targets. Empty = provider default. {model} is substituted with ai_llm_model."
  type        = string
  default     = ""
}

variable "ai_llm_model" {
  description = "LLM model name. For AZURE_OPENAI this is the *deployment* name, sent in the request body, e.g. gpt-4o-mini-dev."
  type        = string
  default     = "gpt-4o-mini"
}

variable "ai_llm_api_key_kv_secret_id" {
  description = "Key Vault secret id for the LLM API key. Empty = no key issued."
  type        = string
  default     = ""
}

variable "deploy_ai_foundry" {
  description = "Create the Azure OpenAI account + deployment."
  type        = bool
  default     = false
}

variable "ai_foundry_location" {
  description = "Region for the Azure OpenAI account. Not var.location — model availability is per region."
  type        = string
  default     = "swedencentral"
}

variable "ai_foundry_deployment_name" {
  description = "Deployment name; what ismd-ai sends as ai_llm_model for AZURE_OPENAI."
  type        = string
  default     = "gpt-4o-mini-dev"
}

variable "ai_foundry_model_name" {
  description = "Underlying model id to deploy."
  type        = string
  default     = "gpt-4o-mini"
}

variable "ai_foundry_model_version" {
  description = "Model version. Must be offered for the chosen SKU in ai_foundry_location."
  type        = string
  default     = "2024-07-18"
}

variable "ai_foundry_deployment_sku" {
  description = "Deployment type. Standard family only — pay-per-token, zero cost at rest."
  type        = string
  default     = "DataZoneStandard"

  validation {
    condition     = contains(["Standard", "GlobalStandard", "DataZoneStandard"], var.ai_foundry_deployment_sku)
    error_message = "Only pay-per-token SKUs are allowed. *ProvisionedManaged bills hourly from creation and must not be set here."
  }
}

variable "ai_foundry_deployment_capacity" {
  description = "Quota in thousands of tokens per minute (TPM)."
  type        = number
  default     = 10
}

variable "ai_app_insights_kv_secret_id" {
  description = "Key Vault secret id for the AI App Insights connection string"
  type        = string
  default     = ""
}

variable "ai_postgres_password_kv_secret_id" {
  description = "Key Vault secret id for the AI app's Postgres password."
  type        = string
  default     = ""
}

variable "ai_db_user" {
  description = "Postgres LOGIN role for the AI app."
  type        = string
  default     = "ismdadmin"
}

variable "ai_ghcr_username" {
  description = "GitHub username/bot account owning the read:packages PAT"
  type        = string
  default     = ""
}

variable "ai_ghcr_token_kv_secret_id" {
  description = "Key Vault secret id for the GHCR PAT. Empty = anonymous pull."
  type        = string
  default     = ""
}

variable "paging_email_recipients" {
  description = "Email addresses (or one mail-enabled group address) that receive paging-tier alerts. Empty list creates no paging action group."
  type        = list(string)
  default     = []
}

variable "alert_card_language" {
  description = "Language for Teams card labels and severity/status mapping (cs|en)."
  type        = string
  default     = "cs"
}

variable "teams_group_id" {
  description = "Teams group (team) ID the Logic App posts alerts to."
  type        = string
  default     = ""
}

variable "teams_channel_id" {
  description = "Teams channel ID within teams_group_id."
  type        = string
  default     = ""
}

variable "validator_site_status" {
  description = "Frontend gating mode for the Validator app: live, coming_soon or maintenance."
  type        = string
  default     = "coming_soon"
}

variable "validator_validation_rules" {
  description = "Validator backend rules switched on/off, keyed by rule file name without .ttl. Unlisted rules keep the image default."
  type        = map(bool)
  default     = {}
}

variable "validator_enable_ontology_violation_download" {
  description = "Validator backend returns conversion output even when validation has ERRORs. Keep false in production."
  type        = bool
  default     = false
}

variable "validator_url_allowed_sources" {
  description = "Addresses the validator may download files from (convert-from-link), without https://: host/path for that exact path, or host for the whole site. Empty turns convert-from-link off."
  type        = list(string)
  default     = []
}

variable "validator_spring_profile" {
  description = "Spring profile of the validator backend. production needs an image that ships application-production.properties."
  type        = string
  default     = "localhost"
}

variable "tool_site_status" {
  description = "Frontend gating mode for the Tool app: live, coming_soon or maintenance."
  type        = string
  default     = "coming_soon"
}

variable "pg_backup_postgres_password_kv_secret_id" {
  description = "Key Vault secret id of the admin password for the backup job."
  type        = string
  default     = ""
}

variable "pg_backup_encryption_key_kv_secret_id" {
  description = "Key Vault secret id of the backup encryption passphrase."
  type        = string
  default     = ""
}

variable "dev_enabled" {
  description = "true = dev running; false = dev switched off (apps at 0 replicas, uptime probe off, alerts suppressed)."
  type        = bool
  default     = null
}

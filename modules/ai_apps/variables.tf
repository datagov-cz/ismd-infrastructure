variable "environment" {
  description = "Deployment environment (dev, test, prod)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the AI container app"
  type        = string
}

variable "container_app_environment_id" {
  description = "Shared Container App Environment ID"
  type        = string
}

variable "backend_app_name" {
  description = "Base name of the AI backend container app (env suffix appended)"
  type        = string
  default     = "ismd-ai"
}

variable "backend_image" {
  description = "Container image for the AI backend (without tag)"
  type        = string
}

variable "backend_image_tag" {
  description = "Container image tag for the AI backend"
  type        = string
  default     = "latest"
}

variable "postgres_server_id" {
  description = "Resource ID of the Postgres Flexible Server hosting the ismd_ai database"
  type        = string
}

variable "postgres_fqdn" {
  description = "FQDN of the Postgres Flexible Server hosting the ismd_ai database"
  type        = string
}

variable "postgres_db_name" {
  description = "Database name for the AI service (created on the shared server)"
  type        = string
  default     = "ismd_ai"
}

variable "postgres_user" {
  description = "Postgres user the AI service connects as (the server's admin login)"
  type        = string
}

variable "postgres_password_kv_secret_id" {
  description = "Key Vault secret id for the Postgres password."
  type        = string
}

variable "llm_enabled" {
  description = "Enable LLM calls."
  type        = bool
  default     = false
}

variable "llm_provider" {
  description = "LLM provider identifier"
  type        = string
  default     = "OPENAI"
}

variable "llm_model" {
  description = "LLM model name"
  type        = string
  default     = "gpt-4o-mini"
}

variable "llm_endpoint_url" {
  description = "Optional custom LLM endpoint URL (empty = provider default)"
  type        = string
  default     = ""
}

variable "llm_max_tokens" {
  description = "Max tokens per LLM completion"
  type        = number
  default     = 1024
}

variable "llm_temperature" {
  description = "LLM sampling temperature"
  type        = number
  default     = 0.2
}

variable "llm_timeout" {
  description = "LLM request timeout (Spring duration, e.g. 60s)"
  type        = string
  default     = "60s"
}

variable "llm_api_key_kv_secret_id" {
  description = "Key Vault secret id for the LLM API key. Empty = no key issued."
  type        = string
  default     = ""
}

variable "sparql_endpoint_url" {
  description = "SPARQL endpoint the service queries for class samples"
  type        = string
  default     = "https://opendata.eselpoint.gov.cz/sparql"
}

variable "tokens_max_allowed_per_day" {
  description = "Daily token budget per the AI service."
  type        = number
  default     = 1000
}

variable "app_environment" {
  description = "App environment mode: 'development' disables OIDC (all endpoints open); 'production' requires valid Keycloak JWTs."
  type        = string
  default     = "development"
}

variable "oidc_issuer_uri" {
  description = "Keycloak OIDC issuer URI (used only when app_environment = production)"
  type        = string
  default     = ""
}

variable "oidc_jwk_set_uri" {
  description = "Keycloak JWKS URI (used only when app_environment = production). Prefer the internal Keycloak URL to avoid public round-trips."
  type        = string
  default     = ""
}

variable "ghcr_username" {
  description = "GitHub username/bot account owning the read:packages PAT used to pull the private image"
  type        = string
  default     = ""
}

variable "ghcr_token_kv_secret_id" {
  description = "Key Vault secret id for the GHCR PAT. Empty = anonymous pull (public package)."
  type        = string
  default     = ""
}

variable "app_insights_kv_secret_id" {
  description = "Key Vault secret id for the App Insights connection string."
  type        = string
}

variable "enable_app_insights_agent" {
  description = "Load the Application Insights Java agent via JAVA_TOOL_OPTIONS. The deployed image must contain /app/applicationinsights-agent.jar or the JVM fails to start."
  type        = bool
  default     = false
}

variable "workload_profile_name" {
  description = "Workload profile name for the container app (Consumption = null)"
  type        = string
  default     = "Consumption"
}

variable "min_replicas" {
  description = "Minimum replicas for the AI backend. 0 = scaled to zero — the dev on/off switch."
  type        = number
  default     = 1
}

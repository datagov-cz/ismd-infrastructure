variable "app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the backend's app-insights connection string (e.g. https://ismd-kv-<env>.vault.azure.net/secrets/app-insights-connection-string)."
  type        = string
}

variable "enable_app_insights_agent" {
  description = "Load the Application Insights Java agent on the backend via JAVA_TOOL_OPTIONS. The deployed image must contain /app/applicationinsights-agent.jar or the JVM fails to start."
  type        = bool
  default     = false
}

variable "enable_frontend_app_insights" {
  description = "Enable server-side Application Insights on the Next.js frontend by injecting OTEL_SERVICE_NAME. The deployed frontend image must contain the @azure/monitor-opentelemetry dependency."
  type        = bool
  default     = false
}

variable "outbox_done_retention" {
  description = "How long DONE outbox rows are kept before the prune scheduler removes them, as an ISO-8601 duration (e.g. P30D)."
  type        = string
  default     = "P30D"
}

variable "nkd_sparql_endpoint" {
  description = "NKD SPARQL endpoint the backend queries, injected as NKD_SPARQL_ENDPOINT. The path segment must stay percent-encoded (slovn%C3%ADky)."
  type        = string
  default     = ""
}

variable "nkod_sparql_endpoint" {
  description = "NKOD catalogue SPARQL endpoint the backend queries (dcat:Dataset), injected as NKOD_SPARQL_ENDPOINT. An empty value is still set on the container."
  type        = string
  default     = ""
}

variable "postgres_password_kv_secret_id" {
  description = "Versionless KV secret id for the backend's postgres password, pulled via the backend identity."
  type        = string
}

variable "keycloak_client_secret_kv_secret_id" {
  description = "Versionless KV secret id for the backend's keycloak client secret, pulled via the backend identity."
  type        = string
}

variable "esbirka_api_key_kv_secret_id" {
  description = "Versionless KV secret id for the e-Sbirka REST API key. Empty leaves ESBIRKA_API_KEY unset; there is no inline form."
  type        = string
  default     = ""
}

variable "frontend_app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the frontend's app-insights connection string."
  type        = string
}

variable "frontend_nextauth_secret_kv_secret_id" {
  description = "Versionless KV secret id for the frontend's NextAuth secret."
  type        = string
}

variable "frontend_keycloak_client_secret_kv_secret_id" {
  description = "Versionless KV secret id for the frontend's keycloak client secret."
  type        = string
}

variable "frontend_site_preview_secret_kv_secret_id" {
  description = "Versionless KV secret id for the frontend's site-preview bypass secret. Empty = no site-preview secret."
  type        = string
  default     = ""
}

variable "keycloak_admin_password_kv_secret_id" {
  description = "Versionless KV secret id for the keycloak admin password."
  type        = string
}

variable "keycloak_db_password_kv_secret_id" {
  description = "Versionless KV secret id for the keycloak DB password."
  type        = string
}

variable "keycloak_app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the keycloak container's app-insights connection string."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
}

variable "backend_external_enabled" {
  description = "Enable external ingress on tool-backend. False = internal-only BFF."
  type        = bool
  default     = false
}

variable "location" {
  description = "Azure region for resources"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the tool resource group"
  type        = string
}

variable "shared_resource_group_name" {
  description = "Name of the shared resource group"
  type        = string
}

variable "container_app_environment_id" {
  description = "ID of the container app environment"
  type        = string
}

variable "container_app_environment_default_domain" {
  description = "Default domain of the container app environment"
  type        = string
}

variable "app_gateway_public_ip" {
  description = "Public IP address of the Application Gateway"
  type        = string
}

variable "app_gateway_hostname" {
  description = "Hostname for the environment"
  type        = string
  default     = ""
}

variable "frontend_image" {
  description = "Base container image URL for the frontend (without tag)"
  type        = string
}

variable "frontend_image_tag" {
  description = "Tag for the frontend container image"
  type        = string
}

variable "backend_image" {
  description = "Base container image URL for the backend (without tag)"
  type        = string
}

variable "backend_image_tag" {
  description = "Tag for the backend container image"
  type        = string
}

variable "frontend_app_name" {
  description = "Name of the frontend container app"
  type        = string
  default     = "ismd-tool-frontend"
}

variable "backend_app_name" {
  description = "Name of the backend container app"
  type        = string
  default     = "ismd-tool-backend"
}

variable "validator_backend_app_name" {
  description = "Full name of the validator backend container app (e.g. ismd-validator-backend-dev). The tool BE calls it internally by app name over the shared Container App Environment; ingress listens on port 80, so no port is appended."
  type        = string
}

variable "ai_backend_full_app_name" {
  description = "Full name of the AI backend container app (e.g. ismd-ai-dev), called internally by app name like the validator. Empty = ISMD_AI_SERVICE_URL is not set."
  type        = string
  default     = ""
}

variable "workload_profile_name" {
  description = "Name of the workload profile to use for the container apps"
  type        = string
  default     = "Consumption"
}

variable "additional_cors_origins" {
  description = "List of additional CORS origins to allow"
  type        = list(string)
  default     = []
}

variable "tool_base_path" {
  description = "Optional base path prefix for tool app routes (e.g. /popisujeme). Use empty string for root deployment."
  type        = string
  default     = "/popisujeme"
}

variable "site_status" {
  description = "Frontend gating mode. 'live' serves the app normally; 'coming_soon' and 'maintenance' rewrite all traffic to the matching gated page (the Next.js middleware reads this env var)."
  type        = string
  default     = "live"
  validation {
    condition     = contains(["live", "coming_soon", "maintenance"], var.site_status)
    error_message = "site_status must be one of: live, coming_soon, maintenance."
  }
}

variable "min_replicas" {
  description = "Minimum replicas for every tool app (frontend, backend, Keycloak, Fuseki). 0 = scaled to zero."
  type        = number
  default     = 1
}

variable "keycloak_hostname_as_url" {
  description = "Pass Keycloak its hostname as a full URL. Required by Keycloak 26, rejected by 24, so set it together with the image."
  type        = bool
  default     = false
}

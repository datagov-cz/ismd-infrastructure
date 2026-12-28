variable "backend_app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the validator backend's app-insights connection string."
  type        = string
}

variable "enable_app_insights_agent" {
  description = "Load the Application Insights Java agent on the validator backend via JAVA_TOOL_OPTIONS. The image must contain the agent jar, otherwise the JVM fails to start."
  type        = bool
  default     = false
}

variable "frontend_app_insights_kv_secret_id" {
  description = "Versionless KV secret id for the validator frontend's app-insights connection string."
  type        = string
}

variable "frontend_site_preview_secret_kv_secret_id" {
  description = "Versionless KV secret id for the validator frontend's site-preview secret. Empty = no site-preview secret."
  type        = string
  default     = ""
}

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
}

variable "location" {
  description = "Azure region for resources"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the validator resource group"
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

variable "app_gateway_public_ip" {
  description = "Public IP address of the Application Gateway"
  type        = string
}

variable "app_gateway_hostname" {
  description = "Hostname of the environment, used for CORS origins"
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

variable "backend_port" {
  description = "Port the backend Tomcat binds to; must match the running image's Spring server.port"
  type        = number
}

variable "frontend_app_name" {
  description = "Name of the frontend container app"
  type        = string
  default     = "ismd-validator-frontend"
}

variable "enable_frontend_app_insights" {
  description = "Activate server-side Application Insights on the Next.js frontend by setting OTEL_SERVICE_NAME. The image must include the @azure/monitor-opentelemetry dependency."
  type        = bool
  default     = false
}

variable "backend_app_name" {
  description = "Name of the backend container app"
  type        = string
  default     = "ismd-validator-backend"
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

variable "site_status" {
  description = "Frontend gating mode. 'live' serves the app normally; 'coming_soon' and 'maintenance' rewrite all traffic to the matching gated page (the Next.js middleware reads this env var)."
  type        = string
  default     = "live"
  validation {
    condition     = contains(["live", "coming_soon", "maintenance"], var.site_status)
    error_message = "site_status must be one of: live, coming_soon, maintenance."
  }
}

variable "frontend_min_replicas" {
  description = "Minimum replicas for the validator frontend. A cold Next.js replica takes 10-15s to become ready and requests in that window get a 503."
  type        = number
  default     = 1

  validation {
    condition     = var.frontend_min_replicas >= 0
    error_message = "frontend_min_replicas must not be negative (0 = scaled to zero, the dev on/off switch)."
  }
}

variable "backend_min_replicas" {
  description = "Minimum replicas for the validator backend; 0 scales it to zero."
  type        = number
  default     = 1
}

variable "validation_rules" {
  description = <<-EOT
    Validation rules switched on (true) or off (false), keyed by rule file name without .ttl
    (ismd-validator-backend: src/main/resources/validation/rules/). Overrides the image's
    application*.properties; rules not listed keep the image defaults. Enabling a rule the
    deployed image does not contain makes the backend refuse to start.
  EOT
  type        = map(bool)
  default     = {}

  validation {
    condition     = alltrue([for rule in keys(var.validation_rules) : can(regex("^(local|global)-", rule))])
    error_message = "validation_rules keys must be rule names starting with local- or global- (file name without .ttl)."
  }
}

variable "enable_ontology_violation_download" {
  description = "Return conversion output even when validation has ERRORs. Keep false in production."
  type        = bool
  default     = false
}

variable "url_allowed_sources" {
  description = "Addresses the validator may download files from (convert-from-link), without https://: host/path for that exact path, or host for the whole site. Empty turns convert-from-link off."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for source in var.url_allowed_sources : can(regex("^[^\\s/:*,@?#]+(/[^\\s:*,@?#]+)?$", source))])
    error_message = "url_allowed_sources entries must look like data.gov.cz or data.gov.cz/sparql (no https://, port, query or wildcard)."
  }
}

variable "spring_profile" {
  description = "Spring profile of the backend. Profiles other than localhost get SERVER_PORT pinned to backend_port."
  type        = string
  default     = "localhost"
}

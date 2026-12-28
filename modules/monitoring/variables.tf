variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the monitoring resources (typically the shared RG of this env)"
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "ID of the Log Analytics workspace this env's resources ship logs to; scope for log-based alert rules."
  type        = string
}

variable "application_insights_id" {
  description = "ID of the App Insights resource this env's apps emit telemetry to; scope for availability alert rules."
  type        = string
}

variable "app_insights_instrumentation_key" {
  description = "Instrumentation key of the App Insights resource, used by the uptime probe Logic App."
  type        = string
  sensitive   = true
}

variable "container_app_environment_id" {
  description = "ID of the shared Container App Environment; scope for its diagnostic setting."
  type        = string
}

variable "alert_card_language" {
  description = "Language for Teams card labels and severity/status mapping. One of: cs, en."
  type        = string
  default     = "cs"

  validation {
    condition     = contains(["cs", "en"], var.alert_card_language)
    error_message = "alert_card_language must be 'cs' or 'en'."
  }
}

variable "postgres_maintenance_window" {
  description = "The env's Postgres custom maintenance window (UTC). Alerts fired within postgres_maintenance_banner_minutes of its start get a maintenance banner; null means no banner."
  type = object({
    day_of_week  = number
    start_hour   = number
    start_minute = number
  })
  default = null
}

variable "postgres_maintenance_banner_minutes" {
  description = "Minutes after the maintenance window start during which an alert still gets the banner."
  type        = number
  default     = 120
}

variable "teams_group_id" {
  description = "Azure AD Group ID of the Teams team that owns the alert channel."
  type        = string
  default     = ""
}

variable "teams_channel_id" {
  description = "ID of the Teams channel that receives alert cards (the channel within the team identified by teams_group_id)."
  type        = string
  default     = ""
}

variable "container_apps" {
  description = "Map of Container Apps to attach alert rules to. Key = friendly slug used in alert rule names. Value = { id, name, memory_gib }; the memory_high threshold is 85% of memory_gib (default 1)."
  type = map(object({
    id         = string
    name       = string
    memory_gib = optional(number, 1)
  }))
  default = {}
}

variable "postgres_servers" {
  description = "Map of Postgres Flexible Servers to attach alert rules to. Key = friendly slug. Value = { id, name }."
  type = map(object({
    id   = string
    name = string
  }))
  default = {}
}

variable "enable_service_health_alerts" {
  description = "Create the subscription-scoped Service Health alert (planned maintenance, incidents) for all services. Enable in one env only."
  type        = bool
  default     = false
}

variable "application_gateway_id" {
  description = "Resource ID of the shared Application Gateway. Empty string disables AppGW alert rules."
  type        = string
  default     = ""
}

variable "appgw_backend_settings" {
  description = "This environment's AppGW backend pools, used to scope the AppGW alerts to its own backends. Each entry = { pool, http_settings } naming a backend pool and its backend HTTP settings. An empty list applies no filter."
  type = list(object({
    pool          = string
    http_settings = string
  }))
  default = []
}

variable "log_analytics_daily_cap_gb" {
  description = "Daily ingestion cap (GB) configured on the Log Analytics workspace; the near-cap alert fires at 80% of it."
  type        = number
  default     = 0.5
}

variable "availability_tests" {
  description = "Map of public endpoints to probe. Key = friendly slug used in probe and alert names. Value = { url, expected_status_code }."
  type = map(object({
    url                  = string
    expected_status_code = optional(number, 200)
  }))
  default = {}
}

variable "paging_email_recipients" {
  description = "Email addresses that receive paging-tier alerts. An empty list creates no paging action group."
  type        = list(string)
  default     = []
}

variable "uptime_enabled" {
  description = "Whether the uptime probe Logic App runs."
  type        = bool
  default     = true
}

variable "enable_notification_switch" {
  description = "Create the alert processing rule that can suppress this environment's alert notifications (see suppress_notifications)."
  type        = bool
  default     = false
}

variable "enable_fuseki_auth_alert" {
  description = "Create the alert on the tool backend's 'Fuseki HTTP error (status 401)' log line."
  type        = bool
  default     = false
}

variable "enable_fuseki_lock_alert" {
  description = "Create the alert on Fuseki failing to get its TDB2/Lucene lock for 15+ minutes."
  type        = bool
  default     = false
}

variable "enable_postgres_backup_alert" {
  description = "Create the alert on the Postgres logical-backup job uploading nothing for its weekly run."
}

variable "enable_fuseki_backup_alert" {
  description = "Create the alert on the Fuseki dump job failing, or no upload or skip in 26 hours."
  type        = bool
  default     = false
}

variable "suppress_notifications" {
  description = "Suppress notifications for every alert in resource_group_name except al-dia-service-health. Requires enable_notification_switch."
  type        = bool
  default     = false
}

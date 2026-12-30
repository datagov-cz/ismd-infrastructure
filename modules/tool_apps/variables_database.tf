variable "deploy_postgres" {
  description = "Whether to use the shared PostgreSQL Flexible Server (creates the tool and keycloak databases on it)"
  type        = bool
  default     = true
}

variable "deploy_fuseki" {
  description = "Whether to deploy Fuseki as a container app"
  type        = bool
  default     = true
}

variable "postgres_url" {
  description = "JDBC URL for PostgreSQL, used when deploy_postgres = false"
  type        = string
  sensitive   = true
  default     = ""
}

variable "postgres_db_name" {
  description = "Name of the PostgreSQL database"
  type        = string
  default     = "ismd_tool_db"
}

variable "backend_db_user" {
  description = "Dedicated Postgres LOGIN role for the tool backend (e.g. ismd_tool_app). The tool password secret holds that role's password."
  type        = string
}

variable "postgres_server_id" {
  description = "Resource id of the shared Flexible Server (modules/postgres output server_id). The tool and keycloak databases are created against it."
  type        = string
  default     = ""
}

variable "postgres_fqdn" {
  description = "FQDN of the shared Flexible Server (modules/postgres output fqdn), used to build the JDBC URLs."
  type        = string
  default     = ""
}

variable "fuseki_url" {
  description = "URL for Apache Jena Fuseki (external, if not deploying Fuseki container)"
  type        = string
  default     = ""
}

variable "fuseki_image" {
  description = "Container image for Fuseki"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-fuseki:latest"
}

variable "fuseki_cpu" {
  description = "Fuseki vCPU. On the Consumption profile cpu:memory must be 1:2 (e.g. 1.5 / 3Gi)."
  type        = number
  default     = 1.0
}

variable "fuseki_memory" {
  description = "Fuseki memory, e.g. \"6Gi\". On the Consumption profile cpu:memory must be 1:2."
  type        = string
  default     = "6Gi"
}

variable "fuseki_jvm_args" {
  description = "JVM_ARGS for fuseki-server, e.g. \"-Xmx2g\". Empty = Jena's script default, -Xmx4G."
  type        = string
  default     = ""
}

variable "fuseki_username" {
  description = "Basic-auth user shared by the backend and Fuseki. Not secret. Only A-Z a-z 0-9 _ - (the Fuseki image refuses anything else)."
  type        = string
  default     = "ismd"
}

variable "fuseki_password_kv_secret_id" {
  description = "Versionless KV secret id of the Fuseki password. Empty = no credentials anywhere, open Fuseki. Set = the backend sends them and the Fuseki KV identity is created."
  type        = string
  default     = ""
}

variable "fuseki_auth_enforced" {
  description = "Fuseki gets the credential and FUSEKI_AUTH_REQUIRED=true, so it rejects anonymous calls and refuses to start without it. Needs fuseki_password_kv_secret_id, and the backend already deployed with it. Changing this creates a Fuseki revision (TDB2 lock: deactivate the old one first)."
  type        = bool
  default     = false

  validation {
    condition     = !var.fuseki_auth_enforced || var.fuseki_password_kv_secret_id != ""
    error_message = "fuseki_auth_enforced needs fuseki_password_kv_secret_id."
  }
}


variable "enable_fuseki_backups" {
  description = "Create the Fuseki quad-dump job and its own storage account. Needs fuseki_password_kv_secret_id."
  type        = bool
  default     = false
}

variable "fuseki_backup_cron_expression" {
  description = "Cron for the Fuseki dump job, UTC."
  type        = string
  default     = "30 1 * * *"
}

variable "fuseki_backup_daily_retention_days" {
  description = "Retention for daily/ dumps, in days. Sets BOTH the immutability period and the lifecycle delete age; they must stay equal."
  type        = number
  default     = 14
}

variable "fuseki_backup_monthly_retention_days" {
  description = "Retention for monthly/ dumps, in days. Sets BOTH the immutability period and the lifecycle delete age; they must stay equal."
  type        = number
  default     = 90
}

variable "fuseki_backup_skip_if_unreachable" {
  description = "Exit 0 without dumping when Fuseki's ping fails. For environments that switch off (dev); elsewhere an unreachable Fuseki fails the run."
  type        = bool
  default     = false
}

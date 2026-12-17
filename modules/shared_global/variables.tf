variable "location" {
  description = "The Azure region where all resources should be created"
  type        = string
}

variable "domain_name_label" {
  description = "The domain name label for the IPv6 public IP"
  type        = string
  default     = "ismd-appgw-ipv6"
}

variable "keyvault_operator_object_ids" {
  description = "Entra object ids granted data-plane secret management (Get/List/Set/Delete/Recover) on the global Key Vault."
  type        = list(string)
  default     = []
}

variable "deploy_acs" {
  description = "Provision ACS Email resources (communication service + email service + domains) for Keycloak transactional email."
  type        = bool
  default     = true
}

variable "acs_name" {
  description = "Name of the Azure Communication Service resource. Also forms the first segment of the SMTP username (<acs_name>.<entra-app-id>.<tenant-id>)."
  type        = string
  default     = "ismd-acs"
}

variable "acs_email_name" {
  description = "Name of the Email Communication Service subresource."
  type        = string
  default     = "ismd-email"
}

variable "acs_data_location" {
  description = "Data residency location for ACS (where email metadata is stored). 'Europe' keeps data in the EU; 'Germany' matches the germanywestcentral region exactly."
  type        = string
  default     = "Europe"
}

variable "acs_enable_custom_domain" {
  description = "Create the CustomerManaged custom sender domain resource."
  type        = bool
  default     = true
}

variable "acs_custom_sender_domain" {
  description = "Custom sender domain for ACS Email."
  type        = string
  default     = "slovnik.gov.cz"
}

variable "acs_custom_domain_verified" {
  description = "Whether the custom domain is verified in ACS; when true it is associated with the ACS resource."
  type        = bool
  default     = false
}

variable "waf_mode" {
  description = "WAF policy mode. 'Prevention' blocks matching requests (required for the rate-limit rule to enforce); 'Detection' only logs."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "waf_mode must be either 'Detection' or 'Prevention'."
  }
}

variable "keycloak_admin_ips" {
  description = "Public IPv4 addresses allowed to reach the Keycloak admin console, admin API and master realm. No default: a missing value must stop the plan."
  type        = list(string)

  validation {
    condition     = length(var.keycloak_admin_ips) > 0 && alltrue([for ip in var.keycloak_admin_ips : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", ip))])
    error_message = "keycloak_admin_ips needs at least one plain IPv4 address (no ranges)."
  }
}

variable "keycloak_admin_log_only_hostnames" {
  description = "Hostnames where requests to the non-public Keycloak paths from other addresses are only logged. Every other Host, including unknown ones, is blocked."
  type        = list(string)
  default     = []
}

variable "trusted_proxy_ips" {
  description = "DIA's nginx proxies in front of the gateway. Only their X-Forwarded-For is trusted."
  type        = list(string)
  default     = ["20.223.24.77", "20.191.50.182"]
}

variable "waf_rate_limit_threshold" {
  description = "Max requests per client IP within waf_rate_limit_duration before the rate-limit rule blocks (HTTP 429)."
  type        = number
  default     = 300
}

variable "waf_rate_limit_duration" {
  description = "Sliding window for the rate-limit rule. Allowed values: 'OneMin', 'FiveMins'."
  type        = string
  default     = "OneMin"

  validation {
    condition     = contains(["OneMin", "FiveMins"], var.waf_rate_limit_duration)
    error_message = "waf_rate_limit_duration must be 'OneMin' or 'FiveMins'."
  }
}

variable "frontend_fqdn" {
  description = "FQDN of the DEV frontend container app"
  type        = string
  default     = ""
}

variable "backend_fqdn" {
  description = "FQDN of the DEV backend container app"
  type        = string
  default     = ""
}

variable "dev_hostname" {
  description = "Hostname for DEV (e.g., ismd.oha03.dia.gov.cz)"
  type        = string
  default     = ""
}

variable "test_hostname" {
  description = "Hostname for TEST (e.g., ismd.slovník-test.dia.gov.cz) — use punycode"
  type        = string
  default     = ""
}

variable "prod_hostname" {
  description = "Hostname for PROD (e.g., ismd.slovník.gov.cz) — use punycode"
  type        = string
  default     = ""
}

variable "frontend_fqdn_test" {
  description = "FQDN of the frontend container app in TEST"
  type        = string
  default     = ""
}

variable "backend_fqdn_test" {
  description = "FQDN of the backend container app in TEST"
  type        = string
  default     = ""
}

variable "frontend_fqdn_prod" {
  description = "FQDN of the frontend container app in PROD"
  type        = string
  default     = ""
}

variable "backend_fqdn_prod" {
  description = "FQDN of the backend container app in PROD"
  type        = string
  default     = ""
}

variable "ssl_certificate_keyvault_secret_id" {
  description = "Versionless Key Vault secret ID of the AppGW HTTPS-listener certificate."
  type        = string
  default     = "https://ismd-kv-global.vault.azure.net/secrets/ismd-prod-https-cert"
}

variable "frontend_app_name" {
  description = "Base name of the frontend container app"
  type        = string
  default     = "ismd-validator-frontend"
}

variable "backend_app_name" {
  description = "Base name of the backend container app"
  type        = string
  default     = "ismd-validator-backend"
}

variable "container_app_environment_domain_dev" {
  description = "Default domain of the DEV Container Apps environment"
  type        = string
  default     = ""
}

variable "container_app_environment_domain_test" {
  description = "Default domain of the TEST Container Apps environment"
  type        = string
  default     = ""
}

variable "container_app_environment_domain_prod" {
  description = "Default domain of the PROD Container Apps environment"
  type        = string
  default     = ""
}

variable "dev_enabled" {
  description = "Dev on/off switch; false empties the dev backend pools."
  type        = bool
}

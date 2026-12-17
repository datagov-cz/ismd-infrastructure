variable "location" {
  description = "Azure region"
  type        = string
  default     = "germanywestcentral"
}

variable "keyvault_operator_object_ids" {
  description = "Entra object ids granted data-plane secret management on the global Key Vault, so operators can seed/rotate secret values via CLI. Set via TF_VAR_keyvault_operator_object_ids in the gitignored shared-global env file."
  type        = list(string)
  default     = []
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

variable "container_app_environment_domain" {
  description = "Default domain of the DEV Container Apps environment when container_app_environment_domain_dev is unset."
  type        = string
  default     = ""
}

variable "container_app_environment_domain_dev" {
  description = "Default domain of the DEV Container Apps environment (e.g., yellowforest-xyz.germanywestcentral.azurecontainerapps.io)"
  type        = string
  default     = ""
}

variable "container_app_environment_domain_test" {
  description = "Default domain of the TEST Container Apps environment (e.g., greenocean-xyz.germanywestcentral.azurecontainerapps.io)"
  type        = string
  default     = ""
}

variable "container_app_environment_domain_prod" {
  description = "Default domain of the PROD Container Apps environment (e.g., bluemountain-xyz.germanywestcentral.azurecontainerapps.io)"
  type        = string
  default     = ""
}

variable "frontend_fqdn" {
  description = "Frontend FQDN for DEV"
  type        = string
  default     = ""
}

variable "backend_fqdn" {
  description = "Backend FQDN for DEV"
  type        = string
  default     = ""
}

variable "dev_hostname" {
  description = "Hostname for DEV (ASCII/punycode)"
  type        = string
  default     = ""
}

variable "test_hostname" {
  description = "Hostname for TEST (ASCII/punycode)"
  type        = string
  default     = ""
}

variable "prod_hostname" {
  description = "Hostname for PROD (ASCII/punycode)"
  type        = string
  default     = ""
}

variable "frontend_fqdn_test" {
  description = "Frontend FQDN for TEST"
  type        = string
  default     = ""
}

variable "backend_fqdn_test" {
  description = "Backend FQDN for TEST"
  type        = string
  default     = ""
}

variable "frontend_fqdn_prod" {
  description = "Frontend FQDN for PROD"
  type        = string
  default     = ""
}

variable "backend_fqdn_prod" {
  description = "Backend FQDN for PROD"
  type        = string
  default     = ""
}

# No default on purpose: a bare plan fails instead of silently switching dev on or off.
variable "dev_enabled" {
  description = "Dev on/off switch: false empties the four dev backend pools on the shared App Gateway."
  type        = bool
}

variable "keycloak_admin_ips" {
  description = "Public IPv4 addresses allowed to reach the Keycloak admin side. Set via TF_VAR_keycloak_admin_ips; never commit the addresses."
  type        = list(string)
}

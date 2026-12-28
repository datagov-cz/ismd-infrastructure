variable "environment" {
  description = "The environment name (e.g., dev, test, prod)"
  type        = string
}

variable "resource_group_name" {
  description = "The name of the resource group to create"
  type        = string
}

variable "location" {
  description = "The Azure region where resources will be created"
  type        = string
}

variable "vnet_address_space" {
  description = "IPv4 address space for the VNet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "vnet_address_space_ipv6" {
  description = "IPv6 address space for the VNet"
  type        = string
  default     = "fd00:db8:deca::/48"
}

variable "validator_subnet_address_prefix" {
  description = "Address prefix for the validator subnet"
  type        = string
  default     = "10.0.2.0/23"
}

variable "tool_subnet_address_prefix" {
  description = "Address prefix for the tool subnet"
  type        = string
  default     = "10.0.4.0/23"
}

variable "private_endpoint_subnet_address_prefix" {
  description = "Address prefix for the private-endpoint subnet (not delegated). Empty creates no subnet."
  type        = string
  default     = ""
}

variable "dedicated_workload_profile" {
  description = "Whether to keep the dedicated \"default\" workload profile; false leaves Consumption only."
  type        = bool
  default     = true
}

variable "workload_profile_type" {
  description = "Workload profile type for the shared Container App Environment"
  type        = string
  default     = "D4"
}

variable "workload_profile_min_count" {
  description = "Minimum number of instances for the workload profile"
  type        = number
  default     = 1
}

variable "workload_profile_max_count" {
  description = "Maximum number of instances for the workload profile"
  type        = number
  default     = 3
}

variable "log_analytics_daily_cap_gb" {
  description = "Daily ingestion cap for the Log Analytics workspace in GB. Hard limit: ingestion pauses until UTC midnight when hit."
  type        = number
  default     = 0.5
}

variable "app_insights_daily_cap_gb" {
  description = "Daily ingestion cap for Application Insights in GB. Hard limit: ingestion pauses until UTC midnight when hit."
  type        = number
  default     = 0.5
}

variable "enable_egress_nsg" {
  description = "Limit outbound traffic from the app subnet with an NSG."
  type        = bool
  default     = false
}

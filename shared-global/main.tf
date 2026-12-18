terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  subscription_id = "7d72da57-155c-4d56-883e-0e68a747e9e1"
  features {}
}

module "shared_global" {
  source   = "../modules/shared_global"
  location = var.location

  keyvault_operator_object_ids = var.keyvault_operator_object_ids

  frontend_fqdn = var.frontend_fqdn != "" ? var.frontend_fqdn : (
    var.container_app_environment_domain_dev != "" ? "${var.frontend_app_name}-dev.${var.container_app_environment_domain_dev}" :
    (var.container_app_environment_domain != "" ? "${var.frontend_app_name}-dev.${var.container_app_environment_domain}" : "")
  )
  backend_fqdn = var.backend_fqdn != "" ? var.backend_fqdn : (
    var.container_app_environment_domain_dev != "" ? "${var.backend_app_name}-dev.${var.container_app_environment_domain_dev}" :
    (var.container_app_environment_domain != "" ? "${var.backend_app_name}-dev.${var.container_app_environment_domain}" : "")
  )

  frontend_fqdn_test = var.frontend_fqdn_test != "" ? var.frontend_fqdn_test : (
    var.container_app_environment_domain_test != "" ? "${var.frontend_app_name}-test.${var.container_app_environment_domain_test}" : ""
  )
  backend_fqdn_test = var.backend_fqdn_test != "" ? var.backend_fqdn_test : (
    var.container_app_environment_domain_test != "" ? "${var.backend_app_name}-test.${var.container_app_environment_domain_test}" : ""
  )

  frontend_fqdn_prod = var.frontend_fqdn_prod != "" ? var.frontend_fqdn_prod : (
    var.container_app_environment_domain_prod != "" ? "${var.frontend_app_name}-prod.${var.container_app_environment_domain_prod}" : ""
  )
  backend_fqdn_prod = var.backend_fqdn_prod != "" ? var.backend_fqdn_prod : (
    var.container_app_environment_domain_prod != "" ? "${var.backend_app_name}-prod.${var.container_app_environment_domain_prod}" : ""
  )

  dev_hostname  = var.dev_hostname
  dev_enabled   = var.dev_enabled
  test_hostname = var.test_hostname
  prod_hostname = var.prod_hostname

  frontend_app_name                     = var.frontend_app_name
  backend_app_name                      = var.backend_app_name
  container_app_environment_domain_dev  = var.container_app_environment_domain_dev
  container_app_environment_domain_test = var.container_app_environment_domain_test
  container_app_environment_domain_prod = var.container_app_environment_domain_prod

  # Per end user (the rule groups by the X-Forwarded-For client IP). Heavy legitimate users peak near
  # 400 requests/min and the SPA's first load is bursty, so lowering this blocks real users.
  waf_rate_limit_threshold = 600

  keycloak_admin_ips                = var.keycloak_admin_ips
  keycloak_admin_log_only_hostnames = [var.test_hostname, var.prod_hostname]
}

output "resource_group_name" {
  value = module.shared_global.resource_group_name
}

output "global_keyvault_name" {
  value = module.shared_global.global_keyvault_name
}

output "global_keyvault_uri" {
  value = module.shared_global.global_keyvault_uri
}

output "vnet_id" {
  value = module.shared_global.vnet_id
}

output "vnet_name" {
  value = module.shared_global.vnet_name
}

output "app_gateway_public_ip_address" {
  value = module.shared_global.app_gateway_public_ip_address
}

output "app_gateway_id" {
  value = module.shared_global.app_gateway_id
}

output "acs_name" {
  value = module.shared_global.acs_name
}

output "acs_id" {
  value = module.shared_global.acs_id
}

output "acs_managed_sender_domain" {
  value = module.shared_global.acs_managed_sender_domain
}

output "acs_managed_from_address" {
  value = module.shared_global.acs_managed_from_address
}

output "acs_smtp_host" {
  value = module.shared_global.acs_smtp_host
}

output "acs_custom_domain_verification_records" {
  value = module.shared_global.acs_custom_domain_verification_records
}

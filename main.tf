terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
  }
}

provider "azurerm" {
  subscription_id = "7d72da57-155c-4d56-883e-0e68a747e9e1"
  features {
    # Resource groups can be deleted while they still contain resources.
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

data "terraform_remote_state" "shared_global" {
  backend = "azurerm"
  config = {
    resource_group_name  = "ismd-shared-tfstate"
    storage_account_name = "ismdtfstate"
    container_name       = "tfstate"
    key                  = "ismd-shared-global.tfstate"
    use_azuread_auth     = true
  }
}

module "dev" {
  count  = terraform.workspace == "dev" ? 1 : 0
  source = "./environments/dev"

  dev_enabled = var.dev_enabled

  environment        = "dev"
  location           = var.location
  frontend_image     = var.frontend_image
  frontend_image_tag = var.frontend_image_tag
  backend_image      = var.backend_image
  backend_image_tag  = var.backend_image_tag
  backend_port       = var.backend_port

  frontend_app_name = var.frontend_app_name
  backend_app_name  = var.backend_app_name

  additional_cors_origins = var.additional_cors_origins
  app_gateway_hostname    = var.app_gateway_hostname

  shared_resource_group_name    = var.shared_resource_group_name
  validator_resource_group_name = var.validator_resource_group_name
  tool_resource_group_name      = var.tool_resource_group_name

  keyvault_operator_object_ids = var.keyvault_operator_object_ids

  tool_frontend_image     = var.tool_frontend_image
  tool_frontend_image_tag = var.tool_frontend_image_tag
  tool_backend_image      = var.tool_backend_image
  tool_backend_image_tag  = var.tool_backend_image_tag
  tool_frontend_app_name  = var.tool_frontend_app_name
  tool_backend_app_name   = var.tool_backend_app_name

  tool_nkd_sparql_endpoint = var.tool_nkd_sparql_endpoint

  tool_nkod_sparql_endpoint = var.tool_nkod_sparql_endpoint

  admin_allowed_ips                        = var.admin_allowed_ips
  tool_postgres_url                        = var.tool_postgres_url
  tool_postgres_password                   = var.tool_postgres_password
  pg_backup_postgres_password_kv_secret_id = var.pg_backup_postgres_password_kv_secret_id
  pg_backup_encryption_key_kv_secret_id    = var.pg_backup_encryption_key_kv_secret_id
  tool_fuseki_url                          = var.tool_fuseki_url
  tool_base_path                           = var.tool_base_path
  tool_deploy_keycloak                     = var.tool_deploy_keycloak
  tool_keycloak_image                      = var.tool_keycloak_image
  tool_keycloak_image_tag                  = var.tool_keycloak_image_tag
  tool_keycloak_app_name                   = var.tool_keycloak_app_name
  tool_keycloak_admin_user                 = var.tool_keycloak_admin_user
  tool_keycloak_hostname                   = var.tool_keycloak_hostname
  tool_keycloak_realm                      = var.tool_keycloak_realm
  tool_keycloak_issuer_uri                 = var.tool_keycloak_issuer_uri
  tool_keycloak_client_id                  = var.tool_keycloak_client_id
  tool_keycloak_idp_hint                   = var.tool_keycloak_idp_hint
  tool_keycloak_acr_values                 = var.tool_keycloak_acr_values
  tool_keycloak_nia_enabled                = var.tool_keycloak_nia_enabled
  tool_caais_client_id                     = var.tool_caais_client_id
  tool_caais_p12_kv_secret_id              = var.tool_caais_p12_kv_secret_id

  tool_caais_keystore_password_kv_secret_id = var.tool_caais_keystore_password_kv_secret_id
  tool_nia_p12_kv_secret_id                 = var.tool_nia_p12_kv_secret_id
  tool_nia_keystore_password_kv_secret_id   = var.tool_nia_keystore_password_kv_secret_id

  tool_app_insights_kv_secret_id           = var.tool_app_insights_kv_secret_id
  tool_postgres_password_kv_secret_id      = var.tool_postgres_password_kv_secret_id
  tool_keycloak_client_secret_kv_secret_id = var.tool_keycloak_client_secret_kv_secret_id
  tool_esbirka_api_key_kv_secret_id        = var.tool_esbirka_api_key_kv_secret_id
  tool_fuseki_password_kv_secret_id        = var.tool_fuseki_password_kv_secret_id
  tool_fuseki_auth_enforced                = var.tool_fuseki_auth_enforced

  tool_frontend_app_insights_kv_secret_id           = var.tool_frontend_app_insights_kv_secret_id
  tool_frontend_nextauth_secret_kv_secret_id        = var.tool_frontend_nextauth_secret_kv_secret_id
  tool_frontend_keycloak_client_secret_kv_secret_id = var.tool_frontend_keycloak_client_secret_kv_secret_id
  tool_frontend_site_preview_secret_kv_secret_id    = var.tool_frontend_site_preview_secret_kv_secret_id

  tool_keycloak_admin_password_kv_secret_id = var.tool_keycloak_admin_password_kv_secret_id
  tool_keycloak_db_password_kv_secret_id    = var.tool_keycloak_db_password_kv_secret_id
  tool_keycloak_app_insights_kv_secret_id   = var.tool_keycloak_app_insights_kv_secret_id

  deploy_tool_apps = var.deploy_tool_apps

  deploy_ai_apps                    = var.deploy_ai_apps
  ai_resource_group_name            = var.ai_resource_group_name
  ai_backend_app_name               = var.ai_backend_app_name
  ai_backend_image                  = var.ai_backend_image
  ai_backend_image_tag              = var.ai_backend_image_tag
  ai_app_environment                = var.ai_app_environment
  ai_tokens_max_allowed_per_day     = var.ai_tokens_max_allowed_per_day
  ai_llm_enabled                    = var.ai_llm_enabled
  ai_llm_provider                   = var.ai_llm_provider
  ai_llm_endpoint_url               = var.ai_llm_endpoint_url
  ai_llm_model                      = var.ai_llm_model
  ai_llm_api_key_kv_secret_id       = var.ai_llm_api_key_kv_secret_id
  deploy_ai_foundry                 = var.deploy_ai_foundry
  ai_foundry_location               = var.ai_foundry_location
  ai_foundry_deployment_name        = var.ai_foundry_deployment_name
  ai_foundry_model_name             = var.ai_foundry_model_name
  ai_foundry_model_version          = var.ai_foundry_model_version
  ai_foundry_deployment_sku         = var.ai_foundry_deployment_sku
  ai_foundry_deployment_capacity    = var.ai_foundry_deployment_capacity
  ai_app_insights_kv_secret_id      = var.ai_app_insights_kv_secret_id
  ai_postgres_password_kv_secret_id = var.ai_postgres_password_kv_secret_id
  ai_ghcr_username                  = var.ai_ghcr_username

  tool_backend_db_user       = var.tool_backend_db_user
  tool_keycloak_db_user      = var.tool_keycloak_db_user
  ai_db_user                 = var.ai_db_user
  ai_ghcr_token_kv_secret_id = var.ai_ghcr_token_kv_secret_id

  paging_email_recipients = var.paging_email_recipients
  alert_card_language     = var.alert_card_language
  teams_group_id          = var.teams_group_id
  teams_channel_id        = var.teams_channel_id

  validator_site_status = var.validator_site_status
  tool_site_status      = var.tool_site_status

  validator_validation_rules                   = var.validator_validation_rules
  validator_enable_ontology_violation_download = var.validator_enable_ontology_violation_download
  validator_url_allowed_sources                = var.validator_url_allowed_sources
  validator_spring_profile                     = var.validator_spring_profile

  validator_backend_app_insights_kv_secret_id         = var.validator_backend_app_insights_kv_secret_id
  validator_frontend_app_insights_kv_secret_id        = var.validator_frontend_app_insights_kv_secret_id
  validator_frontend_site_preview_secret_kv_secret_id = var.validator_frontend_site_preview_secret_kv_secret_id

  shared_global_vnet_id             = try(data.terraform_remote_state.shared_global.outputs.vnet_id, "")
  shared_global_vnet_name           = try(data.terraform_remote_state.shared_global.outputs.vnet_name, "")
  shared_global_resource_group_name = try(data.terraform_remote_state.shared_global.outputs.resource_group_name, "")
  app_gateway_public_ip_address     = try(data.terraform_remote_state.shared_global.outputs.app_gateway_public_ip_address, "")
  shared_global_app_gateway_id      = try(data.terraform_remote_state.shared_global.outputs.app_gateway_id, "")
}

module "test" {
  count  = terraform.workspace == "test" ? 1 : 0
  source = "./environments/test"

  tool_backend_db_user  = var.tool_backend_db_user
  tool_keycloak_db_user = var.tool_keycloak_db_user

  deploy_ai_apps                    = var.deploy_ai_apps
  ai_resource_group_name            = var.ai_resource_group_name
  ai_backend_app_name               = var.ai_backend_app_name
  ai_backend_image                  = var.ai_backend_image
  ai_backend_image_tag              = var.ai_backend_image_tag
  ai_app_environment                = var.ai_app_environment
  ai_tokens_max_allowed_per_day     = var.ai_tokens_max_allowed_per_day
  ai_llm_enabled                    = var.ai_llm_enabled
  ai_llm_provider                   = var.ai_llm_provider
  ai_llm_endpoint_url               = var.ai_llm_endpoint_url
  ai_llm_model                      = var.ai_llm_model
  ai_llm_api_key_kv_secret_id       = var.ai_llm_api_key_kv_secret_id
  deploy_ai_foundry                 = var.deploy_ai_foundry
  ai_foundry_location               = var.ai_foundry_location
  ai_foundry_deployment_name        = var.ai_foundry_deployment_name
  ai_foundry_model_name             = var.ai_foundry_model_name
  ai_foundry_model_version          = var.ai_foundry_model_version
  ai_foundry_deployment_sku         = var.ai_foundry_deployment_sku
  ai_foundry_deployment_capacity    = var.ai_foundry_deployment_capacity
  ai_app_insights_kv_secret_id      = var.ai_app_insights_kv_secret_id
  ai_postgres_password_kv_secret_id = var.ai_postgres_password_kv_secret_id
  ai_ghcr_username                  = var.ai_ghcr_username
  ai_db_user                        = var.ai_db_user
  ai_ghcr_token_kv_secret_id        = var.ai_ghcr_token_kv_secret_id

  environment = "test"
  location    = var.location

  keyvault_operator_object_ids = var.keyvault_operator_object_ids

  frontend_image     = var.frontend_image
  frontend_image_tag = var.frontend_image_tag
  backend_image      = var.backend_image
  backend_image_tag  = var.backend_image_tag
  backend_port       = var.backend_port
  frontend_app_name  = var.frontend_app_name
  backend_app_name   = var.backend_app_name

  shared_resource_group_name    = var.shared_resource_group_name
  validator_resource_group_name = var.validator_resource_group_name
  tool_resource_group_name      = var.tool_resource_group_name

  tool_frontend_image     = var.tool_frontend_image
  tool_frontend_image_tag = var.tool_frontend_image_tag
  tool_backend_image      = var.tool_backend_image
  tool_backend_image_tag  = var.tool_backend_image_tag
  tool_frontend_app_name  = var.tool_frontend_app_name
  tool_backend_app_name   = var.tool_backend_app_name

  tool_nkd_sparql_endpoint = var.tool_nkd_sparql_endpoint

  tool_nkod_sparql_endpoint = var.tool_nkod_sparql_endpoint

  admin_allowed_ips                        = var.admin_allowed_ips
  tool_postgres_url                        = var.tool_postgres_url
  tool_postgres_password                   = var.tool_postgres_password
  pg_backup_postgres_password_kv_secret_id = var.pg_backup_postgres_password_kv_secret_id
  pg_backup_encryption_key_kv_secret_id    = var.pg_backup_encryption_key_kv_secret_id
  tool_fuseki_url                          = var.tool_fuseki_url
  tool_base_path                           = var.tool_base_path
  tool_deploy_keycloak                     = var.tool_deploy_keycloak
  tool_keycloak_image                      = var.tool_keycloak_image
  tool_keycloak_image_tag                  = var.tool_keycloak_image_tag
  tool_keycloak_app_name                   = var.tool_keycloak_app_name
  tool_keycloak_admin_user                 = var.tool_keycloak_admin_user
  tool_keycloak_hostname                   = var.tool_keycloak_hostname
  tool_keycloak_realm                      = var.tool_keycloak_realm
  tool_keycloak_issuer_uri                 = var.tool_keycloak_issuer_uri
  tool_keycloak_client_id                  = var.tool_keycloak_client_id
  tool_keycloak_idp_hint                   = var.tool_keycloak_idp_hint
  tool_keycloak_acr_values                 = var.tool_keycloak_acr_values
  tool_keycloak_nia_enabled                = var.tool_keycloak_nia_enabled
  tool_caais_client_id                     = var.tool_caais_client_id
  tool_caais_p12_kv_secret_id              = var.tool_caais_p12_kv_secret_id

  tool_caais_keystore_password_kv_secret_id = var.tool_caais_keystore_password_kv_secret_id
  tool_nia_p12_kv_secret_id                 = var.tool_nia_p12_kv_secret_id
  tool_nia_keystore_password_kv_secret_id   = var.tool_nia_keystore_password_kv_secret_id

  tool_app_insights_kv_secret_id           = var.tool_app_insights_kv_secret_id
  tool_postgres_password_kv_secret_id      = var.tool_postgres_password_kv_secret_id
  tool_keycloak_client_secret_kv_secret_id = var.tool_keycloak_client_secret_kv_secret_id
  tool_esbirka_api_key_kv_secret_id        = var.tool_esbirka_api_key_kv_secret_id
  tool_fuseki_password_kv_secret_id        = var.tool_fuseki_password_kv_secret_id
  tool_fuseki_auth_enforced                = var.tool_fuseki_auth_enforced

  tool_frontend_app_insights_kv_secret_id           = var.tool_frontend_app_insights_kv_secret_id
  tool_frontend_nextauth_secret_kv_secret_id        = var.tool_frontend_nextauth_secret_kv_secret_id
  tool_frontend_keycloak_client_secret_kv_secret_id = var.tool_frontend_keycloak_client_secret_kv_secret_id
  tool_frontend_site_preview_secret_kv_secret_id    = var.tool_frontend_site_preview_secret_kv_secret_id

  tool_keycloak_admin_password_kv_secret_id = var.tool_keycloak_admin_password_kv_secret_id
  tool_keycloak_db_password_kv_secret_id    = var.tool_keycloak_db_password_kv_secret_id
  tool_keycloak_app_insights_kv_secret_id   = var.tool_keycloak_app_insights_kv_secret_id

  additional_cors_origins = var.additional_cors_origins
  app_gateway_hostname    = var.app_gateway_hostname

  deploy_tool_apps = var.deploy_tool_apps

  paging_email_recipients = var.paging_email_recipients
  alert_card_language     = var.alert_card_language
  teams_group_id          = var.teams_group_id
  teams_channel_id        = var.teams_channel_id

  validator_site_status = var.validator_site_status
  tool_site_status      = var.tool_site_status

  validator_validation_rules                   = var.validator_validation_rules
  validator_enable_ontology_violation_download = var.validator_enable_ontology_violation_download
  validator_url_allowed_sources                = var.validator_url_allowed_sources
  validator_spring_profile                     = var.validator_spring_profile

  validator_backend_app_insights_kv_secret_id         = var.validator_backend_app_insights_kv_secret_id
  validator_frontend_app_insights_kv_secret_id        = var.validator_frontend_app_insights_kv_secret_id
  validator_frontend_site_preview_secret_kv_secret_id = var.validator_frontend_site_preview_secret_kv_secret_id

  shared_global_vnet_id             = try(data.terraform_remote_state.shared_global.outputs.vnet_id, "")
  shared_global_vnet_name           = try(data.terraform_remote_state.shared_global.outputs.vnet_name, "")
  shared_global_resource_group_name = try(data.terraform_remote_state.shared_global.outputs.resource_group_name, "")
  app_gateway_public_ip_address     = try(data.terraform_remote_state.shared_global.outputs.app_gateway_public_ip_address, "")
  shared_global_app_gateway_id      = try(data.terraform_remote_state.shared_global.outputs.app_gateway_id, "")
}

module "prod" {
  count  = terraform.workspace == "prod" ? 1 : 0
  source = "./environments/prod"

  tool_backend_db_user  = var.tool_backend_db_user
  tool_keycloak_db_user = var.tool_keycloak_db_user

  deploy_ai_apps                    = var.deploy_ai_apps
  ai_resource_group_name            = var.ai_resource_group_name
  ai_backend_app_name               = var.ai_backend_app_name
  ai_backend_image                  = var.ai_backend_image
  ai_backend_image_tag              = var.ai_backend_image_tag
  ai_app_environment                = var.ai_app_environment
  ai_tokens_max_allowed_per_day     = var.ai_tokens_max_allowed_per_day
  ai_llm_enabled                    = var.ai_llm_enabled
  ai_llm_provider                   = var.ai_llm_provider
  ai_llm_endpoint_url               = var.ai_llm_endpoint_url
  ai_llm_model                      = var.ai_llm_model
  ai_llm_api_key_kv_secret_id       = var.ai_llm_api_key_kv_secret_id
  deploy_ai_foundry                 = var.deploy_ai_foundry
  ai_foundry_location               = var.ai_foundry_location
  ai_foundry_deployment_name        = var.ai_foundry_deployment_name
  ai_foundry_model_name             = var.ai_foundry_model_name
  ai_foundry_model_version          = var.ai_foundry_model_version
  ai_foundry_deployment_sku         = var.ai_foundry_deployment_sku
  ai_foundry_deployment_capacity    = var.ai_foundry_deployment_capacity
  ai_app_insights_kv_secret_id      = var.ai_app_insights_kv_secret_id
  ai_postgres_password_kv_secret_id = var.ai_postgres_password_kv_secret_id
  ai_ghcr_username                  = var.ai_ghcr_username
  ai_db_user                        = var.ai_db_user
  ai_ghcr_token_kv_secret_id        = var.ai_ghcr_token_kv_secret_id

  environment = "prod"
  location    = var.location

  keyvault_operator_object_ids = var.keyvault_operator_object_ids

  frontend_image     = var.frontend_image
  frontend_image_tag = var.frontend_image_tag
  backend_image      = var.backend_image
  backend_image_tag  = var.backend_image_tag
  backend_port       = var.backend_port
  frontend_app_name  = var.frontend_app_name
  backend_app_name   = var.backend_app_name

  shared_resource_group_name    = var.shared_resource_group_name
  validator_resource_group_name = var.validator_resource_group_name
  tool_resource_group_name      = var.tool_resource_group_name

  tool_frontend_image     = var.tool_frontend_image
  tool_frontend_image_tag = var.tool_frontend_image_tag
  tool_backend_image      = var.tool_backend_image
  tool_backend_image_tag  = var.tool_backend_image_tag
  tool_frontend_app_name  = var.tool_frontend_app_name
  tool_backend_app_name   = var.tool_backend_app_name

  tool_nkd_sparql_endpoint = var.tool_nkd_sparql_endpoint

  tool_nkod_sparql_endpoint = var.tool_nkod_sparql_endpoint

  admin_allowed_ips                        = var.admin_allowed_ips
  tool_postgres_url                        = var.tool_postgres_url
  tool_postgres_password                   = var.tool_postgres_password
  pg_backup_postgres_password_kv_secret_id = var.pg_backup_postgres_password_kv_secret_id
  pg_backup_encryption_key_kv_secret_id    = var.pg_backup_encryption_key_kv_secret_id
  tool_fuseki_url                          = var.tool_fuseki_url
  tool_base_path                           = var.tool_base_path
  tool_deploy_keycloak                     = var.tool_deploy_keycloak
  tool_keycloak_image                      = var.tool_keycloak_image
  tool_keycloak_image_tag                  = var.tool_keycloak_image_tag
  tool_keycloak_app_name                   = var.tool_keycloak_app_name
  tool_keycloak_admin_user                 = var.tool_keycloak_admin_user
  tool_keycloak_hostname                   = var.tool_keycloak_hostname
  tool_keycloak_realm                      = var.tool_keycloak_realm
  tool_keycloak_issuer_uri                 = var.tool_keycloak_issuer_uri
  tool_keycloak_client_id                  = var.tool_keycloak_client_id
  tool_keycloak_idp_hint                   = var.tool_keycloak_idp_hint
  tool_keycloak_acr_values                 = var.tool_keycloak_acr_values
  tool_keycloak_nia_enabled                = var.tool_keycloak_nia_enabled
  tool_caais_client_id                     = var.tool_caais_client_id
  tool_caais_p12_kv_secret_id              = var.tool_caais_p12_kv_secret_id
  tool_esbirka_api_key_kv_secret_id        = var.tool_esbirka_api_key_kv_secret_id
  tool_fuseki_password_kv_secret_id        = var.tool_fuseki_password_kv_secret_id
  tool_fuseki_auth_enforced                = var.tool_fuseki_auth_enforced

  tool_caais_keystore_password_kv_secret_id = var.tool_caais_keystore_password_kv_secret_id
  tool_nia_p12_kv_secret_id                 = var.tool_nia_p12_kv_secret_id
  tool_nia_keystore_password_kv_secret_id   = var.tool_nia_keystore_password_kv_secret_id

  tool_app_insights_kv_secret_id           = var.tool_app_insights_kv_secret_id
  tool_postgres_password_kv_secret_id      = var.tool_postgres_password_kv_secret_id
  tool_keycloak_client_secret_kv_secret_id = var.tool_keycloak_client_secret_kv_secret_id

  tool_frontend_app_insights_kv_secret_id           = var.tool_frontend_app_insights_kv_secret_id
  tool_frontend_nextauth_secret_kv_secret_id        = var.tool_frontend_nextauth_secret_kv_secret_id
  tool_frontend_keycloak_client_secret_kv_secret_id = var.tool_frontend_keycloak_client_secret_kv_secret_id
  tool_frontend_site_preview_secret_kv_secret_id    = var.tool_frontend_site_preview_secret_kv_secret_id

  tool_keycloak_admin_password_kv_secret_id = var.tool_keycloak_admin_password_kv_secret_id
  tool_keycloak_db_password_kv_secret_id    = var.tool_keycloak_db_password_kv_secret_id
  tool_keycloak_app_insights_kv_secret_id   = var.tool_keycloak_app_insights_kv_secret_id

  additional_cors_origins = var.additional_cors_origins
  app_gateway_hostname    = var.app_gateway_hostname

  deploy_tool_apps = var.deploy_tool_apps

  paging_email_recipients = var.paging_email_recipients
  alert_card_language     = var.alert_card_language
  teams_group_id          = var.teams_group_id
  teams_channel_id        = var.teams_channel_id

  validator_site_status = var.validator_site_status
  tool_site_status      = var.tool_site_status

  validator_validation_rules                   = var.validator_validation_rules
  validator_enable_ontology_violation_download = var.validator_enable_ontology_violation_download
  validator_url_allowed_sources                = var.validator_url_allowed_sources
  validator_spring_profile                     = var.validator_spring_profile

  validator_backend_app_insights_kv_secret_id         = var.validator_backend_app_insights_kv_secret_id
  validator_frontend_app_insights_kv_secret_id        = var.validator_frontend_app_insights_kv_secret_id
  validator_frontend_site_preview_secret_kv_secret_id = var.validator_frontend_site_preview_secret_kv_secret_id

  shared_global_vnet_id             = try(data.terraform_remote_state.shared_global.outputs.vnet_id, "")
  shared_global_vnet_name           = try(data.terraform_remote_state.shared_global.outputs.vnet_name, "")
  shared_global_resource_group_name = try(data.terraform_remote_state.shared_global.outputs.resource_group_name, "")
  app_gateway_public_ip_address     = try(data.terraform_remote_state.shared_global.outputs.app_gateway_public_ip_address, "")
  shared_global_app_gateway_id      = try(data.terraform_remote_state.shared_global.outputs.app_gateway_id, "")
}

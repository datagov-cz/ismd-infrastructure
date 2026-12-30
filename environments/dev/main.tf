module "shared" {
  source = "../../modules/shared"

  environment                            = var.environment
  location                               = var.location
  resource_group_name                    = var.shared_resource_group_name
  vnet_address_space                     = "10.0.0.0/16"
  vnet_address_space_ipv6                = "fd00:db8:deca::/48"
  validator_subnet_address_prefix        = "10.0.2.0/23"
  private_endpoint_subnet_address_prefix = "10.0.6.0/24"

  log_analytics_daily_cap_gb = 1

  dedicated_workload_profile = false

  enable_egress_nsg = true
}

module "validator_apps" {
  source = "../../modules/validator_apps"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.validator_resource_group_name

  shared_resource_group_name   = var.shared_resource_group_name
  container_app_environment_id = module.shared.shared_container_app_environment_id

  frontend_image     = var.frontend_image
  frontend_image_tag = var.frontend_image_tag

  frontend_min_replicas = var.dev_enabled ? 1 : 0
  backend_min_replicas  = var.dev_enabled ? 1 : 0

  backend_image     = var.backend_image
  backend_image_tag = var.backend_image_tag
  backend_port      = var.backend_port

  app_gateway_public_ip = var.app_gateway_public_ip_address
  app_gateway_hostname  = var.app_gateway_hostname

  additional_cors_origins = var.additional_cors_origins

  frontend_app_name = var.frontend_app_name
  backend_app_name  = var.backend_app_name

  workload_profile_name = "Consumption"

  site_status = var.validator_site_status

  validation_rules                   = var.validator_validation_rules
  enable_ontology_violation_download = var.validator_enable_ontology_violation_download
  url_allowed_sources                = var.validator_url_allowed_sources
  spring_profile                     = var.validator_spring_profile

  enable_app_insights_agent = true

  backend_app_insights_kv_secret_id         = var.validator_backend_app_insights_kv_secret_id
  frontend_app_insights_kv_secret_id        = var.validator_frontend_app_insights_kv_secret_id
  frontend_site_preview_secret_kv_secret_id = var.validator_frontend_site_preview_secret_kv_secret_id

  depends_on = [
    module.shared,
    azurerm_resource_group.validator
  ]
}

locals {
  postgres_maintenance_window = { day_of_week = 0, start_hour = 0, start_minute = 0 }
}

module "postgres" {
  count  = var.deploy_tool_apps ? 1 : 0
  source = "../../modules/postgres"

  environment = var.environment
  location    = var.location

  # Changing resource_group_name on an existing server forces replacement (total data loss).
  resource_group_name = var.shared_resource_group_name

  postgres_admin_user     = "ismdadmin"
  postgres_admin_password = var.tool_postgres_password
  postgres_sku_name       = "B_Standard_B1ms"
  postgres_storage_mb     = 32768

  private_endpoint_subnet_id = module.shared.private_endpoint_subnet_id
  vnet_id                    = module.shared.virtual_network_id

  app_outbound_ips  = []
  admin_allowed_ips = var.admin_allowed_ips

  maintenance_window = local.postgres_maintenance_window

  log_analytics_workspace_id = module.shared.shared_log_analytics_workspace_id

  enable_logical_backups       = true
  container_app_environment_id = module.shared.shared_container_app_environment_id
  backup_databases             = ["ismd_tool_db", "keycloak_db", "ismd_ai"]

  backup_postgres_password_kv_secret_id = var.pg_backup_postgres_password_kv_secret_id
  backup_encryption_key_kv_secret_id    = var.pg_backup_encryption_key_kv_secret_id
}

moved {
  from = module.postgres[0].azurerm_private_dns_zone.postgres[0]
  to   = module.postgres[0].azurerm_private_dns_zone.postgres
}

moved {
  from = module.postgres[0].azurerm_private_dns_zone_virtual_network_link.postgres[0]
  to   = module.postgres[0].azurerm_private_dns_zone_virtual_network_link.postgres
}

moved {
  from = module.postgres[0].azurerm_private_endpoint.postgres[0]
  to   = module.postgres[0].azurerm_private_endpoint.postgres
}

module "tool_apps" {
  count  = var.deploy_tool_apps ? 1 : 0
  source = "../../modules/tool_apps"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.tool_resource_group_name

  shared_resource_group_name               = var.shared_resource_group_name
  container_app_environment_id             = module.shared.shared_container_app_environment_id
  container_app_environment_default_domain = module.shared.shared_container_app_environment_default_domain

  frontend_image     = var.tool_frontend_image
  frontend_image_tag = var.tool_frontend_image_tag
  backend_image      = var.tool_backend_image
  backend_image_tag  = var.tool_backend_image_tag

  backend_external_enabled = true

  app_gateway_public_ip = var.app_gateway_public_ip_address
  app_gateway_hostname  = var.app_gateway_hostname

  additional_cors_origins = var.additional_cors_origins

  frontend_app_name = var.tool_frontend_app_name
  backend_app_name  = var.tool_backend_app_name

  nkd_sparql_endpoint = var.tool_nkd_sparql_endpoint

  nkod_sparql_endpoint = var.tool_nkod_sparql_endpoint

  validator_backend_app_name = module.validator_apps.backend_name

  # Built from the name, not module.ai_apps: that module depends on this one, so the output would cycle.
  ai_backend_full_app_name = var.deploy_ai_apps ? "${var.ai_backend_app_name}-${var.environment}" : ""

  workload_profile_name = "Consumption"

  min_replicas = var.dev_enabled ? 1 : 0

  deploy_postgres  = true
  deploy_fuseki    = true
  postgres_db_name = "ismd_tool_db"

  # Consumption needs cpu:memory 1:2. The heap cap leaves room for TDB2's mmap.
  fuseki_cpu      = 1.5
  fuseki_memory   = "3Gi"
  fuseki_jvm_args = "-Xmx2g"

  fuseki_password_kv_secret_id = var.tool_fuseki_password_kv_secret_id
  fuseki_auth_enforced         = var.tool_fuseki_auth_enforced

  enable_fuseki_backups             = true
  fuseki_backup_skip_if_unreachable = true

  postgres_server_id = module.postgres[0].server_id
  postgres_fqdn      = module.postgres[0].fqdn

  postgres_url = var.tool_postgres_url
  fuseki_url   = var.tool_fuseki_url

  tool_base_path = var.tool_base_path

  site_status = var.tool_site_status

  deploy_keycloak     = var.tool_deploy_keycloak
  keycloak_image      = var.tool_keycloak_image
  keycloak_image_tag  = var.tool_keycloak_image_tag
  keycloak_app_name   = var.tool_keycloak_app_name
  keycloak_admin_user = var.tool_keycloak_admin_user
  keycloak_hostname   = var.tool_keycloak_hostname

  keycloak_hostname_as_url = true

  keycloak_realm       = var.tool_keycloak_realm
  keycloak_issuer_uri  = var.tool_keycloak_issuer_uri
  keycloak_client_id   = var.tool_keycloak_client_id
  keycloak_idp_hint    = var.tool_keycloak_idp_hint
  keycloak_acr_values  = var.tool_keycloak_acr_values
  keycloak_nia_enabled = var.tool_keycloak_nia_enabled
  caais_client_id      = var.tool_caais_client_id

  caais_p12_kv_secret_id               = var.tool_caais_p12_kv_secret_id
  caais_keystore_password_kv_secret_id = var.tool_caais_keystore_password_kv_secret_id

  nia_p12_kv_secret_id               = var.tool_nia_p12_kv_secret_id
  nia_keystore_password_kv_secret_id = var.tool_nia_keystore_password_kv_secret_id

  backend_db_user  = var.tool_backend_db_user
  keycloak_db_user = var.tool_keycloak_db_user

  app_insights_kv_secret_id           = var.tool_app_insights_kv_secret_id
  postgres_password_kv_secret_id      = var.tool_postgres_password_kv_secret_id
  keycloak_client_secret_kv_secret_id = var.tool_keycloak_client_secret_kv_secret_id
  esbirka_api_key_kv_secret_id        = var.tool_esbirka_api_key_kv_secret_id

  frontend_app_insights_kv_secret_id           = var.tool_frontend_app_insights_kv_secret_id
  frontend_nextauth_secret_kv_secret_id        = var.tool_frontend_nextauth_secret_kv_secret_id
  frontend_keycloak_client_secret_kv_secret_id = var.tool_frontend_keycloak_client_secret_kv_secret_id
  frontend_site_preview_secret_kv_secret_id    = var.tool_frontend_site_preview_secret_kv_secret_id

  keycloak_admin_password_kv_secret_id = var.tool_keycloak_admin_password_kv_secret_id
  keycloak_db_password_kv_secret_id    = var.tool_keycloak_db_password_kv_secret_id
  keycloak_app_insights_kv_secret_id   = var.tool_keycloak_app_insights_kv_secret_id

  enable_app_insights_agent = true

  enable_frontend_app_insights = true

  depends_on = [
    module.shared,
    azurerm_resource_group.tool[0]
  ]
}

module "ai_apps" {
  count  = var.deploy_ai_apps ? 1 : 0
  source = "../../modules/ai_apps"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.ai_resource_group_name

  container_app_environment_id = module.shared.shared_container_app_environment_id

  backend_app_name  = var.ai_backend_app_name
  backend_image     = var.ai_backend_image
  backend_image_tag = var.ai_backend_image_tag

  workload_profile_name = "Consumption"

  min_replicas = var.dev_enabled ? 1 : 0

  postgres_server_id             = module.postgres[0].server_id
  postgres_fqdn                  = module.postgres[0].fqdn
  postgres_db_name               = "ismd_ai"
  postgres_user                  = var.ai_db_user
  postgres_password_kv_secret_id = var.ai_postgres_password_kv_secret_id

  llm_enabled              = var.ai_llm_enabled
  llm_provider             = var.ai_llm_provider
  llm_endpoint_url         = var.ai_llm_endpoint_url
  llm_model                = var.ai_llm_model
  llm_api_key_kv_secret_id = var.ai_llm_api_key_kv_secret_id

  # 'production' validates the Keycloak JWT the tool BE forwards; ingress is internal-only.
  app_environment  = var.ai_app_environment
  oidc_issuer_uri  = module.tool_apps[0].keycloak_issuer_uri
  oidc_jwk_set_uri = "${module.tool_apps[0].keycloak_issuer_uri}/protocol/openid-connect/certs"

  tokens_max_allowed_per_day = var.ai_tokens_max_allowed_per_day

  ghcr_username           = var.ai_ghcr_username
  ghcr_token_kv_secret_id = var.ai_ghcr_token_kv_secret_id

  app_insights_kv_secret_id = var.ai_app_insights_kv_secret_id

  depends_on = [
    module.shared,
    module.tool_apps,
    azurerm_resource_group.ai[0]
  ]
}

module "monitoring" {
  source = "../../modules/monitoring"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.shared_resource_group_name

  uptime_enabled             = var.dev_enabled
  enable_notification_switch = true
  suppress_notifications     = !var.dev_enabled

  enable_fuseki_auth_alert = true

  enable_fuseki_lock_alert = true

  enable_postgres_backup_alert = var.deploy_tool_apps

  enable_fuseki_backup_alert = var.deploy_tool_apps

  log_analytics_workspace_id       = module.shared.shared_log_analytics_workspace_id
  log_analytics_daily_cap_gb       = 1
  application_insights_id          = module.shared.app_insights_id
  app_insights_instrumentation_key = module.shared.app_insights_instrumentation_key
  container_app_environment_id     = module.shared.shared_container_app_environment_id

  application_gateway_id = try(var.shared_global_app_gateway_id, "")

  # Scopes the shared gateway's 5xx and unhealthy-host alerts to this env's backends.
  appgw_backend_settings = [
    { pool = "validator-dev-fe-pool", http_settings = "validator-dev-fe-http-settings" },
    { pool = "tool-dev-fe-pool", http_settings = "tool-dev-fe-http-settings" },
    { pool = "tool-dev-keycloak-pool", http_settings = "tool-dev-keycloak-http-settings" },
    { pool = "tool-dev-be-pool", http_settings = "tool-dev-be-http-settings" },
  ]

  teams_group_id   = var.teams_group_id
  teams_channel_id = var.teams_channel_id

  paging_email_recipients = var.paging_email_recipients

  alert_card_language = var.alert_card_language

  postgres_maintenance_window = var.deploy_tool_apps ? local.postgres_maintenance_window : null

  # Paths have no trailing slash: the AppGW 308-redirects the slashed form, which web tests count unreliably.
  availability_tests = {
    "validator-fe" = { url = "https://${var.app_gateway_hostname}/validujeme" }
    "tool-fe"      = { url = "https://${var.app_gateway_hostname}${var.tool_base_path}" }
    "keycloak"     = { url = "https://${var.tool_keycloak_hostname}${var.tool_base_path}/auth/realms/${var.tool_keycloak_realm}/.well-known/openid-configuration" }
  }

  # memory_gib mirrors each container's memory setting; the memory_high alert fires at 85% of it.
  container_apps = merge(
    {
      "validator-be" = {
        id         = module.validator_apps.backend_id
        name       = module.validator_apps.backend_name
        memory_gib = 1
      }
      "validator-fe" = {
        id         = module.validator_apps.frontend_id
        name       = module.validator_apps.frontend_name
        memory_gib = 1
      }
    },
    var.deploy_tool_apps ? {
      "tool-be" = {
        id         = module.tool_apps[0].backend_id
        name       = module.tool_apps[0].backend_name
        memory_gib = 1
      }
      "tool-fe" = {
        id         = module.tool_apps[0].frontend_id
        name       = module.tool_apps[0].frontend_name
        memory_gib = 1
      }
    } : {},
    var.deploy_tool_apps && var.tool_deploy_keycloak ? {
      "keycloak" = {
        id         = module.tool_apps[0].keycloak_id
        name       = module.tool_apps[0].keycloak_name
        memory_gib = 1
      }
    } : {},
    var.deploy_tool_apps ? {
      "fuseki" = {
        id         = module.tool_apps[0].fuseki_id
        name       = module.tool_apps[0].fuseki_name
        memory_gib = 6
      }
    } : {},
    var.deploy_ai_apps ? {
      "ai-be" = {
        id         = module.ai_apps[0].backend_id
        name       = module.ai_apps[0].backend_name
        memory_gib = 1
      }
    } : {},
  )

  enable_service_health_alerts = true

  postgres_servers = var.deploy_tool_apps ? {
    "tool-postgres" = {
      id   = module.postgres[0].server_id
      name = module.postgres[0].name
    }
  } : {}

  # No module-level depends_on: it would defer data.azurerm_client_config on any module.shared
  # change, forcing replacement of the Teams API connection (manual re-consent).
}

moved {
  from = module.monitoring[0]
  to   = module.monitoring
}

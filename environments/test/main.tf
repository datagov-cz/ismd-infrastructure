# Test Environment — module composition
# Variables: variables.tf | Resource groups: resource_groups.tf | Networking: networking.tf | Outputs: outputs.tf

# Shared resources (networking, resource groups, etc.)
module "shared" {
  source = "../../modules/shared"

  environment                            = var.environment
  location                               = var.location
  resource_group_name                    = var.shared_resource_group_name
  vnet_address_space                     = "10.2.0.0/16"        # TEST: 10.2.x.x (avoids conflict with shared-global 10.1.x.x)
  vnet_address_space_ipv6                = "fd00:db8:decc::/48" # TEST: unique IPv6
  validator_subnet_address_prefix        = "10.2.2.0/23"        # TEST: within 10.2.0.0/16
  tool_subnet_address_prefix             = "10.2.4.0/23"        # TEST: within 10.2.0.0/16
  private_endpoint_subnet_address_prefix = "10.2.6.0/24"        # TEST: private endpoints, not delegated
}

# Create validator apps using shared Container App Environment
module "validator_apps" {
  source = "../../modules/validator_apps"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.validator_resource_group_name

  # Required by the module
  shared_resource_group_name   = var.shared_resource_group_name
  container_app_environment_id = module.shared.shared_container_app_environment_id
  # Container Images
  frontend_image     = var.frontend_image
  frontend_image_tag = var.frontend_image_tag
  backend_image      = var.backend_image
  backend_image_tag  = var.backend_image_tag
  backend_port       = var.backend_port

  # IP Restrictions
  app_gateway_public_ip = var.app_gateway_public_ip_address
  app_gateway_hostname  = var.app_gateway_hostname

  # CORS
  additional_cors_origins = var.additional_cors_origins

  # App names
  frontend_app_name = var.frontend_app_name
  backend_app_name  = var.backend_app_name

  # Workload profile configuration
  workload_profile_name = "default"

  # Frontend gating (live | coming_soon | maintenance)
  site_status         = var.validator_site_status
  site_preview_secret = var.validator_site_preview_secret

  # BFF mode toggle — keep false until the deployed frontend image supports BFF.
  use_bff       = var.validator_use_bff
  public_be_url = "https://${var.app_gateway_hostname}/validujeme"

  # Application Insights telemetry
  app_insights_connection_string = module.shared.app_insights_connection_string

  # Class A: KV references (empty = inline value; two-phase cutover)
  backend_app_insights_kv_secret_id         = var.validator_backend_app_insights_kv_secret_id
  frontend_app_insights_kv_secret_id        = var.validator_frontend_app_insights_kv_secret_id
  frontend_site_preview_secret_kv_secret_id = var.validator_frontend_site_preview_secret_kv_secret_id

  depends_on = [
    module.shared,
    azurerm_resource_group.validator
  ]
}

# Shared per-env Postgres Flexible Server. Owned here rather than by tool_apps
# because tool, keycloak and the AI app all have databases on it. Each app module
# creates its own database against server_id.
#
# resource_group_name: still the TOOL rg. Relocating to ismd-shared-test is a
# separate step — changing it here forces replacement (total data loss). Move the
# resource with `az resource move`, re-import the addresses, then change it.
# See docs/postgres-shared-move-plan.md.
locals {
  # Maintenance: Wednesday 00:00 UTC (02:00 Prague) — three days after dev. Shared
  # with module.monitoring, which flags alerts fired inside this window.
  postgres_maintenance_window = { day_of_week = 3, start_hour = 0, start_minute = 0 }
}

module "postgres" {
  count  = var.deploy_tool_apps ? 1 : 0
  source = "../../modules/postgres"

  environment = var.environment
  location    = var.location

  # The server lives in the shared RG, not the tool RG: it backs both the tool
  # and Keycloak databases, so it is a per-env shared resource. Moved in Azure
  # with `az resource move` on 2026-09-02 and re-imported; the config change had
  # to follow the move, because changing resource_group_name on an existing
  # server forces replacement and total data loss.
  resource_group_name = var.shared_resource_group_name

  postgres_admin_user     = "ismdadmin"
  postgres_admin_password = var.tool_postgres_password
  postgres_sku_name       = "B_Standard_B2s" # Burstable for test
  postgres_storage_mb     = 32768            # 32GB

  # Private endpoint in this env's VNet; the apps reach the server through it.
  # allow_azure_services stays true until the private path is verified, then flips
  # to false (see modules/postgres/main.tf).
  enable_private_endpoint    = true
  private_endpoint_subnet_id = module.shared.private_endpoint_subnet_id
  vnet_id                    = module.shared.virtual_network_id
  allow_azure_services       = false

  # Firewall allowlist: operator IPs only. app_outbound_ips is unused — the apps come
  # in over the private endpoint, not the public one.
  app_outbound_ips  = []
  admin_allowed_ips = var.admin_allowed_ips

  maintenance_window = local.postgres_maintenance_window

  # Server logs + Query Store to the env workspace.
  log_analytics_workspace_id = module.shared.shared_log_analytics_workspace_id

  # Per-database logical backups (pg_dump). No ismd_ai on test — the AI app is
  # deployed in dev only, so its database does not exist here.
  enable_logical_backups       = true
  container_app_environment_id = module.shared.shared_container_app_environment_id
  backup_databases             = ["ismd_tool_db", "keycloak_db"]
  backup_encryption_key        = var.pg_backup_encryption_key

  backup_postgres_password_kv_secret_id = var.pg_backup_postgres_password_kv_secret_id
  backup_encryption_key_kv_secret_id    = var.pg_backup_encryption_key_kv_secret_id
}

# Server extracted from modules/tool_apps into modules/postgres (2026-08-12).
# State-address relocation only — the resources themselves are untouched, and the
# plan MUST show 0 to destroy.
moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server.tool[0]
  to   = module.postgres[0].azurerm_postgresql_flexible_server.tool
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_configuration.unaccent[0]
  to   = module.postgres[0].azurerm_postgresql_flexible_server_configuration.unaccent
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_configuration.idle_session_timeout[0]
  to   = module.postgres[0].azurerm_postgresql_flexible_server_configuration.idle_session_timeout
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_configuration.idle_in_transaction_session_timeout[0]
  to   = module.postgres[0].azurerm_postgresql_flexible_server_configuration.idle_in_transaction_session_timeout
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_firewall_rule.allow_azure[0]
  to   = module.postgres[0].azurerm_postgresql_flexible_server_firewall_rule.allow_azure[0]
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_firewall_rule.app_outbound
  to   = module.postgres[0].azurerm_postgresql_flexible_server_firewall_rule.app_outbound
}

moved {
  from = module.tool_apps[0].azurerm_postgresql_flexible_server_firewall_rule.admin
  to   = module.postgres[0].azurerm_postgresql_flexible_server_firewall_rule.admin
}

# Create tool apps using shared Container App Environment
module "tool_apps" {
  count  = var.deploy_tool_apps ? 1 : 0
  source = "../../modules/tool_apps"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.tool_resource_group_name

  # Required by the module
  shared_resource_group_name               = var.shared_resource_group_name
  container_app_environment_id             = module.shared.shared_container_app_environment_id
  container_app_environment_default_domain = module.shared.shared_container_app_environment_default_domain

  # Container Images
  frontend_image     = var.tool_frontend_image
  frontend_image_tag = var.tool_frontend_image_tag
  backend_image      = var.tool_backend_image
  backend_image_tag  = var.tool_backend_image_tag

  # IP Restrictions
  app_gateway_public_ip = var.app_gateway_public_ip_address
  app_gateway_hostname  = var.app_gateway_hostname

  # CORS
  additional_cors_origins = var.additional_cors_origins

  # App names
  frontend_app_name = var.tool_frontend_app_name
  backend_app_name  = var.tool_backend_app_name

  # NKD SPARQL endpoint (NKD_SPARQL_ENDPOINT) — per-environment target.
  nkd_sparql_endpoint = var.tool_nkd_sparql_endpoint

  # NKOD catalogue SPARQL endpoint (NKOD_SPARQL_ENDPOINT) — per-environment target.
  nkod_sparql_endpoint = var.tool_nkod_sparql_endpoint

  # Validator BE the tool BE calls internally (VALIDATION_SERVICE_URL).
  validator_backend_app_name = module.validator_apps.backend_name

  # Workload profile configuration
  workload_profile_name = "default"

  # Database & Fuseki Configuration
  deploy_postgres         = true
  deploy_fuseki           = true
  postgres_db_name        = "ismd_tool_db"
  postgres_admin_user     = "ismdadmin"
  postgres_admin_password = var.tool_postgres_password

  # Fuseki's ~4 GiB was Jena's default -Xmx4G, not the dataset (peak 4.05 GiB over
  # 14 days). Capping the heap halves the reservation on the D4 node; an extra
  # lock-blocked 6 GiB replica on 2026-10-09 had pushed TEST onto a second node.
  fuseki_memory   = "3Gi"
  fuseki_jvm_args = "-Xmx2g"

  # Fuseki basic auth: set the secret id first, enforce once Fuseki runs an image with the login wrapper.
  fuseki_password_kv_secret_id = var.tool_fuseki_password_kv_secret_id
  fuseki_auth_enforced         = var.tool_fuseki_auth_enforced

  # Probes on the image's lock-handover endpoint; flip once Fuseki's image has fuseki-supervise.sh.
  fuseki_lock_handover = var.tool_fuseki_lock_handover

  # The server lives in module.postgres; this module only creates its databases.
  postgres_server_id = module.postgres[0].server_id
  postgres_fqdn      = module.postgres[0].fqdn

  # Fallback external URLs (used if deploy_postgres/fuseki = false)
  postgres_url      = var.tool_postgres_url
  postgres_user     = var.tool_postgres_user
  postgres_password = var.tool_postgres_password
  fuseki_url        = var.tool_fuseki_url

  # Frontend auth
  nextauth_secret = var.tool_nextauth_secret
  tool_base_path  = var.tool_base_path

  # Frontend gating (live | coming_soon | maintenance)
  site_status         = var.tool_site_status
  site_preview_secret = var.tool_site_preview_secret

  # Keycloak / CAAIS
  deploy_keycloak         = var.tool_deploy_keycloak
  enable_caais            = var.tool_enable_caais
  keycloak_image          = var.tool_keycloak_image
  keycloak_image_tag      = var.tool_keycloak_image_tag
  keycloak_app_name       = var.tool_keycloak_app_name
  keycloak_admin_user     = var.tool_keycloak_admin_user
  keycloak_admin_password = var.tool_keycloak_admin_password
  keycloak_hostname       = var.tool_keycloak_hostname
  keycloak_realm          = var.tool_keycloak_realm
  keycloak_issuer_uri     = var.tool_keycloak_issuer_uri
  keycloak_client_id      = var.tool_keycloak_client_id
  keycloak_idp_hint       = var.tool_keycloak_idp_hint
  keycloak_acr_values     = var.tool_keycloak_acr_values
  keycloak_nia_enabled    = var.tool_keycloak_nia_enabled
  keycloak_client_secret  = var.tool_keycloak_client_secret
  caais_client_id         = var.tool_caais_client_id

  # CAAIS mTLS keystore — KV secret ids in ismd-kv-<env>. The p12 id normally points
  # at the auto-exposed secret of the CAAIS KV Certificate object (key generated
  # in-vault, signed cert merged in). Empty until that merge lands; the wiring stays
  # inert while empty even with enable_caais = true. See docs/caais-enable.md.
  caais_p12_kv_secret_id               = var.tool_caais_p12_kv_secret_id
  caais_keystore_password_kv_secret_id = var.tool_caais_keystore_password_kv_secret_id

  # NIA id_token decryption keystore (realm key). Inert while empty.
  nia_p12_kv_secret_id               = var.tool_nia_p12_kv_secret_id
  nia_keystore_password_kv_secret_id = var.tool_nia_keystore_password_kv_secret_id

  # Per-app DB user separation (Phase 2). Empty = admin login until the env flips
  # it. See infrastructure/db/user-separation/README.md.
  backend_db_user  = var.tool_backend_db_user
  keycloak_db_user = var.tool_keycloak_db_user

  # Class A: KV references (empty = inline value; two-phase cutover)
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

  # Application Insights telemetry
  app_insights_connection_string = module.shared.app_insights_connection_string

  depends_on = [
    module.shared,
    azurerm_resource_group.tool[0]
  ]
}

# Monitoring — Action Groups + Logic App posting alerts to Teams
#
# PHASE A: same Phase A channel as DEV (a maintainer's personal Teams channel)
# until supervisor handoff creates the DIA channels.
module "monitoring" {
  count  = var.deploy_monitoring ? 1 : 0
  source = "../../modules/monitoring"

  environment         = var.environment
  location            = var.location
  resource_group_name = var.shared_resource_group_name

  # Watches the backend's Fuseki 401s; on before Fuseki enforces its login.
  enable_fuseki_auth_alert = true

  # Fuseki stuck on its TDB2 lock for 15+ minutes (deadlocked rollout, or a handover that never completes).
  enable_fuseki_lock_alert = true

  log_analytics_workspace_id       = module.shared.shared_log_analytics_workspace_id
  application_insights_id          = module.shared.app_insights_id
  app_insights_instrumentation_key = module.shared.app_insights_instrumentation_key
  container_app_environment_id     = module.shared.shared_container_app_environment_id

  # Shared-global AppGW — cross-state lookup.
  application_gateway_id = try(var.shared_global_app_gateway_id, "")

  # TEST's own AppGW backends — scopes the shared gateway's 5xx + unhealthy-host
  # alerts to TEST only (the gateway also serves dev/prod). validator + tool are
  # deployed in TEST (no tool-be — that pool is dev-only). Keep in sync with
  # var.deploy_tool_apps: drop the tool-test-* entries if tool is undeployed here.
  appgw_backend_settings = [
    { pool = "validator-test-fe-pool", http_settings = "validator-test-fe-http-settings" },
    { pool = "tool-test-fe-pool", http_settings = "tool-test-fe-http-settings" },
    { pool = "tool-test-keycloak-pool", http_settings = "tool-test-keycloak-http-settings" },
  ]

  # Phase B — DIA Teams "ismd-alerts-test" channel (DEV + TEST share the channel).
  # Requires apic-teams-test to be re-authorized in the portal against a DIA identity.
  teams_group_id   = var.teams_group_id
  teams_channel_id = var.teams_channel_id

  paging_email_recipients = var.paging_email_recipients
  alert_card_language     = var.alert_card_language

  # Banner on cards fired in the Postgres maintenance window (null when no server here).
  postgres_maintenance_window = var.deploy_tool_apps ? local.postgres_maintenance_window : null

  # Public-endpoint availability probes.
  # Keycloak omitted: the `ismd` realm doesn't exist in TEST yet.
  # `master` realm exists but probing it doesn't reflect app readiness. Re-add the
  # keycloak probe once the ismd realm is provisioned in TEST.
  availability_tests = {
    "validator-fe" = { url = "https://${var.app_gateway_hostname}/validujeme" }
    "tool-fe"      = { url = "https://${var.app_gateway_hostname}${var.tool_base_path}" }
  }

  # Container Apps to alert on — full set deployed in TEST (same shape as DEV).
  # memory_gib mirrors the container `memory` setting in modules/tool_apps and
  # modules/validator_apps (the modules apply the same value for all envs).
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
        memory_gib = 6 # 2 → 4 (2026-05-26) → 6 (2026-05-27); see modules/tool_apps/database.tf
      }
    } : {},
  )

  postgres_servers = var.deploy_tool_apps ? {
    "tool-postgres" = {
      id   = module.postgres[0].server_id
      name = module.postgres[0].name
    }
  } : {}

  # No module-level depends_on: the module.shared outputs above already order this
  # module, and depends_on would defer data.azurerm_client_config on ANY module.shared
  # change, forcing replacement of the Teams API connection (manual re-consent).
}

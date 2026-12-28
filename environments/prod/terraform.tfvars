# Prod environment configuration
# Most values come from variable defaults in the root module / environments/prod/variables.tf
# and from TF_VAR_* env vars in CI / .env.prod for secrets.

location                      = "germanywestcentral"
shared_resource_group_name    = "ismd-shared-prod"
validator_resource_group_name = "ismd-validator-prod"
tool_resource_group_name      = "ismd-tool-prod"

# Validator container images
frontend_image     = "ghcr.io/datagov-cz/ismd-validator-frontend"
frontend_image_tag = "1.0.6"
backend_image      = "ghcr.io/datagov-cz/ismd-validator-backend"
backend_image_tag  = "1.0.3"

# Tool container images — Terraform ignores image changes after create, so these
# only set what the apps are created with.
tool_frontend_image     = "ghcr.io/datagov-cz/ismd-tool-frontend"
tool_frontend_image_tag = "1.0.7"
tool_backend_image      = "ghcr.io/datagov-cz/ismd-tool-backend"
tool_backend_image_tag  = "1.0.9"

# NKD SPARQL endpoint the tool backend queries (NKD_SPARQL_ENDPOINT).
tool_nkd_sparql_endpoint = "https://data.gov.cz/slovn%C3%ADky/sparql"

# NKOD catalogue SPARQL endpoint the tool backend queries (NKOD_SPARQL_ENDPOINT).
tool_nkod_sparql_endpoint = "https://data.gov.cz/sparql"

# App Gateway hostname for PROD (slovník.gov.cz, IDN-encoded)
app_gateway_hostname   = "xn--slovnk-7va.gov.cz"
tool_keycloak_hostname = "xn--slovnk-7va.gov.cz"

# Custom Keycloak image (nia-oidc broker), same build as TEST. Terraform ignores the image
# after creation (ignore_changes), so this only takes effect when the prod Keycloak is
# CREATED. Without it, prod starts on stock quay.io 24.0.2 and nia_provider_id = "nia-oidc"
# in keycloak-config/prod.tfvars fails.
tool_keycloak_image     = "ghcr.io/datagov-cz/ismd-tool-keycloak"
tool_keycloak_image_tag = "24.0.2-4a5ee62"

# Level of Assurance requested per login. Injected as KEYCLOAK_ACR_VALUES; same as TEST.
tool_keycloak_acr_values = "loalow"

# NIA login button (KEYCLOAK_NIA_ENABLED, frontend >= 1.0.4). Moves with enable_nia in
# keycloak-config/prod.tfvars. The id_token decryption key is NOT wired here (no
# tool_nia_p12_kv_secret_id): on Keycloak 24 it is imported into the realm by hand after
# the prod Keycloak is created. It moves to Terraform with the Keycloak 26 upgrade (vault
# references keep the keystore password out of state; 24 has no vault lookup for it).
tool_keycloak_nia_enabled = true

# App names
frontend_app_name = "ismd-validator-frontend"
backend_app_name  = "ismd-validator-backend"

deploy_tool_apps = true

# Frontend gating
validator_site_status = "live"
tool_site_status      = "live"

# Key Vault secret references (Class A — non-secret pointers; the secret VALUES live
# in ismd-kv-prod). Safe to commit.
tool_app_insights_kv_secret_id                      = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"
tool_backend_db_user                                = "ismd_tool_app"
tool_postgres_password_kv_secret_id                 = "https://ismd-kv-prod.vault.azure.net/secrets/postgres-password-tool"
tool_keycloak_client_secret_kv_secret_id            = "https://ismd-kv-prod.vault.azure.net/secrets/keycloak-client-secret"
tool_esbirka_api_key_kv_secret_id                   = "https://ismd-kv-global.vault.azure.net/secrets/ismd-esbirka-api-key"
tool_fuseki_password_kv_secret_id                   = "https://ismd-kv-prod.vault.azure.net/secrets/fuseki-password"
tool_fuseki_auth_enforced                           = true
tool_frontend_app_insights_kv_secret_id             = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"
tool_frontend_nextauth_secret_kv_secret_id          = "https://ismd-kv-prod.vault.azure.net/secrets/nextauth-secret"
tool_frontend_keycloak_client_secret_kv_secret_id   = "https://ismd-kv-prod.vault.azure.net/secrets/keycloak-client-secret"
tool_frontend_site_preview_secret_kv_secret_id      = "https://ismd-kv-prod.vault.azure.net/secrets/site-preview-secret"
tool_keycloak_admin_password_kv_secret_id           = "https://ismd-kv-prod.vault.azure.net/secrets/keycloak-admin-password"
tool_keycloak_db_user                               = "ismd_keycloak_app"
tool_keycloak_db_password_kv_secret_id              = "https://ismd-kv-prod.vault.azure.net/secrets/postgres-password-keycloak"
tool_keycloak_app_insights_kv_secret_id             = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"
validator_backend_app_insights_kv_secret_id         = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"
validator_frontend_app_insights_kv_secret_id        = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"
validator_frontend_site_preview_secret_kv_secret_id = "https://ismd-kv-prod.vault.azure.net/secrets/site-preview-secret"

# CAAIS mTLS: the auto-exposed secret of the CAAIS KV Certificate object.
tool_caais_client_id                      = "ISMD"
tool_caais_p12_kv_secret_id               = "https://ismd-kv-prod.vault.azure.net/secrets/ismd-caais-prod-cert"
tool_caais_keystore_password_kv_secret_id = "https://ismd-kv-prod.vault.azure.net/secrets/caais-keystore-pw"

pg_backup_postgres_password_kv_secret_id = "https://ismd-kv-prod.vault.azure.net/secrets/postgres-password"
pg_backup_encryption_key_kv_secret_id    = "https://ismd-kv-prod.vault.azure.net/secrets/pg-backup-encryption-key"

deploy_ai_apps    = true
deploy_ai_foundry = true

ai_resource_group_name = "ismd-ai-prod"
ai_backend_image       = "ghcr.io/datagov-cz/ismd-ai"
ai_backend_image_tag   = "0.1.0"

ai_foundry_location            = "swedencentral"
ai_foundry_deployment_name     = "gpt-4o-mini-prod"
ai_foundry_model_name          = "gpt-4o-mini"
ai_foundry_model_version       = "2024-07-18"
ai_foundry_deployment_sku      = "DataZoneStandard"
ai_foundry_deployment_capacity = 50

ai_llm_enabled              = true
ai_llm_provider             = "AZURE_OPENAI"
ai_llm_endpoint_url         = "https://ismd-openai-prod.openai.azure.com/openai/v1/responses"
ai_llm_model                = "gpt-4o-mini-prod"
ai_llm_api_key_kv_secret_id = "https://ismd-kv-prod.vault.azure.net/secrets/app-llm-api-key"

ai_app_environment            = "production"
ai_tokens_max_allowed_per_day = 50000

ai_db_user                        = "ismd_ai_app"
ai_postgres_password_kv_secret_id = "https://ismd-kv-prod.vault.azure.net/secrets/postgres-password-ai"
ai_app_insights_kv_secret_id      = "https://ismd-kv-prod.vault.azure.net/secrets/app-insights-connection-string"

validator_enable_ontology_violation_download = false
validator_url_allowed_sources                = ["xn--slovnk-7va.gov.cz/sparql"] # slovník.gov.cz
validator_validation_rules = {
  "local-alternativní-název-stejný"            = true
  "local-charakteristika-hodnota-regex"        = false
  "local-charakteristika-hodnota-typ"          = true
  "local-charakteristika-hodnota-číselník"     = true
  "local-charakteristiky-rpp-pojmu"            = true
  "local-definice-bez-zdroje"                  = true
  "local-duplikátní-iri-pojmů"                 = true
  "local-duplikátní-název-pojmů"               = true
  "local-iri-končí-lomítkem"                   = true
  "local-název-pojmu"                          = true
  "local-název-slovníku"                       = true
  "local-osamocené-pojmy"                      = true
  "local-popis-pojmu"                          = false
  "local-popis-slovníku"                       = true
  "local-povinné-údaje-pojmu"                  = false
  "local-typ-pojmu"                            = true
  "local-zdroj-ani-související-zdroj"          = true
  "local-zdroj-pojmu"                          = true
  "global-pojem-s-jiným-iri-stejným-názvem"    = false
  "global-pojem-se-stejným-iri"                = true
  "global-pojem-se-stejným-iri-jiným-názvem"   = true
  "global-slovník-s-jiným-iri-stejným-názvem"  = true
  "global-slovník-se-stejným-iri"              = true
  "global-slovník-se-stejným-iri-jiným-názvem" = true
}

# Test environment configuration

location                      = "germanywestcentral"
shared_resource_group_name    = "ismd-shared-test"
validator_resource_group_name = "ismd-validator-test"
tool_resource_group_name      = "ismd-tool-test"

# Validator container images
frontend_image     = "ghcr.io/datagov-cz/ismd-validator-frontend"
frontend_image_tag = "1.0.6"
backend_image      = "ghcr.io/datagov-cz/ismd-validator-backend"
backend_image_tag  = "1.0.3"

# Tool container images (using dev images for TEST)
tool_frontend_image     = "ghcr.io/datagov-cz/ismd-tool-frontend-dev"
tool_frontend_image_tag = "latest"
tool_backend_image      = "ghcr.io/datagov-cz/ismd-tool-backend-dev"
tool_backend_image_tag  = "latest"

# NKD SPARQL endpoint the tool backend queries (NKD_SPARQL_ENDPOINT).
tool_nkd_sparql_endpoint = "https://pod-test.dia.gov.cz/slovn%C3%ADky/sparql"

# NKOD catalogue SPARQL endpoint the tool backend queries (NKOD_SPARQL_ENDPOINT).
tool_nkod_sparql_endpoint = "https://pod-test.dia.gov.cz/sparql"

# App Gateway hostname for TEST
# NOTE: slovnik-test.gov.cz is NOT this environment — it 302s to
# https://datagov-cz.github.io/ssp/. The .dia form below is the real test entry point.
# Its certificate (on DIA's reverse proxy) expired 2026-08-05 12:40 UTC; renewing it is
# a DIA task, not a change here.
app_gateway_hostname   = "xn--slovnk-test-scb.dia.gov.cz"
tool_keycloak_hostname = "xn--slovnk-test-scb.dia.gov.cz"

# Send the frontend's authorization request straight to the CAAIS IdP, skipping the
# Keycloak login page. Injected as KEYCLOAK_IDP_HINT; auth.ts turns it into
# kc_idp_hint. Empty (the default) shows the Keycloak page with local accounts.
# Disabled 2026-08-28: direct redirect off on TEST for now — empty means no
# KEYCLOAK_IDP_HINT env var, so the Keycloak login page is shown (local accounts
# + the CAAIS button). The IdP itself stays enabled. Restore with "caais".
tool_keycloak_idp_hint = ""

# Level of Assurance requested per login. Injected as KEYCLOAK_ACR_VALUES; auth.ts turns
# it into acr_values, which Keycloak forwards to the upstream IdP. NIA reads acr in
# preference to the LoA scope, and both carry the same level (see keycloak-config).
# Inert until enable_nia = true; CAAIS ignores acr_values.
tool_keycloak_acr_values = "loalow"

# Show the NIA login button (and the footer login). Injected as KEYCLOAK_NIA_ENABLED,
# read server-side by the frontend (>= v1.0.4). The nia IdP is enabled in
# keycloak-config/test.tfvars (enable_nia = true).
tool_keycloak_nia_enabled = true

# App names
frontend_app_name = "ismd-validator-frontend"
backend_app_name  = "ismd-validator-backend"

deploy_tool_apps = true

# Frontend gating
# - validator: live
# - tool: coming_soon (still WIP)
validator_site_status = "live"
tool_site_status      = "live"

# Key Vault secret references (Class A — non-secret pointers; the secret VALUES live
# in ismd-kv-test). A URL here flips that app's secret from its inline value to a
# key_vault_secret_id reference resolved by the app's managed identity at runtime.
# Safe to commit (vault + secret name only, no secret material).
tool_app_insights_kv_secret_id                    = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"
tool_backend_db_user                              = "ismd_tool_app"
tool_postgres_password_kv_secret_id               = "https://ismd-kv-test.vault.azure.net/secrets/postgres-password-tool"
tool_keycloak_client_secret_kv_secret_id          = "https://ismd-kv-test.vault.azure.net/secrets/keycloak-client-secret"
tool_esbirka_api_key_kv_secret_id                 = "https://ismd-kv-global.vault.azure.net/secrets/ismd-esbirka-api-key"
tool_fuseki_password_kv_secret_id                 = "https://ismd-kv-test.vault.azure.net/secrets/fuseki-password"
tool_fuseki_auth_enforced                         = true
tool_frontend_app_insights_kv_secret_id           = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"
tool_frontend_nextauth_secret_kv_secret_id        = "https://ismd-kv-test.vault.azure.net/secrets/nextauth-secret"
tool_frontend_keycloak_client_secret_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/keycloak-client-secret"
tool_keycloak_admin_password_kv_secret_id         = "https://ismd-kv-test.vault.azure.net/secrets/keycloak-admin-password"
tool_keycloak_db_user                             = "ismd_keycloak_app"
tool_keycloak_db_password_kv_secret_id            = "https://ismd-kv-test.vault.azure.net/secrets/postgres-password-keycloak"
tool_keycloak_app_insights_kv_secret_id           = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"
validator_backend_app_insights_kv_secret_id       = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"
validator_frontend_app_insights_kv_secret_id      = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"

# CAAIS mTLS. The p12 id is the auto-exposed secret of the CAAIS KV Certificate
# object (key generated in-vault, CAAIS-signed cert merged in) — it yields the PFX
# in base64, which the keycloak init container decodes.
# KV exports that PFX unprotected, but Keycloak can't use an empty password (Quarkus
# reads an empty env var as unset -> null -> UnrecoverableKeyException), so the init
# container re-wraps it with caais-keystore-pw and Keycloak opens it with the same.
# caais_client_id is the AIS shortcut ("zkratka") in CAAIS — an identifier, not a
# secret. CAAIS calls our TEST environment "stage", hence ISMD_stage.
# TEST points at PRODUCTION CAAIS (2026-08-12) — see keycloak-config/test.tfvars for
# why, and for the revert path. The cert below is the PRODUCTION client cert copied
# from ismd-kv-prod; the stage cert (ismd-test-caais-test-cert) is still in the vault.
# The PRODUCTION AIS shortcut, same value as caais_client_id in keycloak-config.
tool_caais_client_id                      = "ISMD"
tool_caais_p12_kv_secret_id               = "https://ismd-kv-test.vault.azure.net/secrets/ismd-test-caais-prod-cert"
tool_caais_keystore_password_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/caais-keystore-pw"

# NIA id_token decryption key. The TEST SeP registration was sent the CAAIS *stage*
# cert, so NIA encrypts to it — confirmed by decrypting a real token 2026-09-16.
# Loaded as a realm key (keycloak-config), separate from the CAAIS mTLS keystore above.
tool_nia_p12_kv_secret_id               = "https://ismd-kv-test.vault.azure.net/secrets/ismd-test-caais-test-cert"
tool_nia_keystore_password_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/nia-keystore-pw"

# Logical-backup job: KV references resolved by its backup_kv identity, so neither value
# is held inline in state. Admin login, not an app role: the job dumps every database.
pg_backup_postgres_password_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/postgres-password"
pg_backup_encryption_key_kv_secret_id    = "https://ismd-kv-test.vault.azure.net/secrets/pg-backup-encryption-key"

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

deploy_ai_apps    = true
deploy_ai_foundry = true

ai_resource_group_name = "ismd-ai-test"
ai_backend_image       = "ghcr.io/datagov-cz/ismd-ai"
ai_backend_image_tag   = "0.1.0"

ai_foundry_location            = "swedencentral"
ai_foundry_deployment_name     = "gpt-4o-mini-test"
ai_foundry_model_name          = "gpt-4o-mini"
ai_foundry_model_version       = "2024-07-18"
ai_foundry_deployment_sku      = "DataZoneStandard"
ai_foundry_deployment_capacity = 50

ai_llm_enabled              = true
ai_llm_provider             = "AZURE_OPENAI"
ai_llm_endpoint_url         = "https://ismd-openai-test.openai.azure.com/openai/v1/responses"
ai_llm_model                = "gpt-4o-mini-test"
ai_llm_api_key_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/app-llm-api-key"

ai_app_environment            = "production"
ai_tokens_max_allowed_per_day = 50000

ai_db_user                        = "ismd_ai_app"
ai_postgres_password_kv_secret_id = "https://ismd-kv-test.vault.azure.net/secrets/postgres-password-ai"
ai_app_insights_kv_secret_id      = "https://ismd-kv-test.vault.azure.net/secrets/app-insights-connection-string"

# Dev Environment — variable declarations

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "dev"
}

variable "deploy_monitoring" {
  description = "Whether to provision the monitoring module (Action Groups + Logic App + Teams notifier). Default false until Phase A is verified end-to-end; flip to true once Logic App connector is authorized and ready to fire."
  type        = bool
  default     = false
}

variable "paging_email_recipients" {
  description = "Email addresses (or one mail-enabled group address) that receive paging-tier alerts. Empty list → no paging action group is created. Use hardcoded individuals until the Entra mail-enabled group exists; then swap to a single group address."
  type        = list(string)
  default     = []
}

variable "alert_card_language" {
  description = "Language for Teams card labels and severity/status mapping (cs|en). Passed through to the monitoring module."
  type        = string
  default     = "cs"
}

variable "teams_group_id" {
  description = "Teams group (team) ID the Logic App posts alerts to. Set via TF_VAR_teams_group_id in the gitignored .env.<env> (Phase A: maintainer test channel; Phase B: DIA channel)."
  type        = string
  default     = ""
}

variable "teams_channel_id" {
  description = "Teams channel ID within teams_group_id. Set via TF_VAR_teams_channel_id in the gitignored .env.<env>."
  type        = string
  default     = ""
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "germanywestcentral"
}

variable "shared_resource_group_name" {
  description = "Name of the shared resource group"
  type        = string
  default     = "ismd-shared-dev"
}

variable "validator_resource_group_name" {
  description = "Name of the validator resource group"
  type        = string
  default     = "ismd-validator-dev"
}

variable "tool_resource_group_name" {
  description = "Name of the tool resource group"
  type        = string
  default     = "ismd-tool-dev"
}

variable "frontend_image" {
  description = "Base container image URL for the frontend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-validator-frontend-dev"
}

variable "frontend_image_tag" {
  description = "Tag for the frontend container image (e.g., 'latest', '1.0.0' or '1.0.0-abc1234')"
  type        = string

  validation {
    condition     = var.frontend_image_tag == "latest" || can(regex("^v?[0-9]+\\.[0-9]+\\.[0-9]+(-[a-zA-Z0-9-]+)?$", var.frontend_image_tag))
    error_message = "The frontend_image_tag must be 'latest' or a valid version number (e.g., '1.0.0' or '1.0.0-abc1234')."
  }
}

variable "backend_image" {
  description = "Base container image URL for the backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-validator-backend-dev"
}



variable "backend_port" {
  description = "Port the backend Tomcat binds to; must match the running image's Spring server.port"
  type        = number
  default     = 8082

  validation {
    condition     = var.backend_port > 0 && var.backend_port < 65536
    error_message = "The backend_port must be a valid TCP port (1-65535)."
  }
}

variable "backend_image_tag" {
  description = "Tag for the backend container image (e.g., 'latest', '1.0.0' or '1.0.0-abc1234')"
  type        = string

  validation {
    condition     = var.backend_image_tag == "latest" || can(regex("^v?[0-9]+\\.[0-9]+\\.[0-9]+(-[a-zA-Z0-9-]+)?$", var.backend_image_tag))
    error_message = "The backend_image_tag must be 'latest' or a valid version number (e.g., '1.0.0' or '1.0.0-abc1234')."
  }
}

variable "tool_frontend_image" {
  description = "Base container image URL for the tool frontend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-frontend-dev"
}

variable "tool_frontend_image_tag" {
  description = "Tag for the tool frontend container image"
  type        = string
  default     = "latest"
}

variable "tool_backend_image" {
  description = "Base container image URL for the tool backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-backend-dev"
}

variable "tool_backend_image_tag" {
  description = "Tag for the tool backend container image"
  type        = string
  default     = "latest"
}

# Variables for connecting to the shared global network
variable "shared_global_vnet_id" {
  description = "ID of the shared global VNet"
  type        = string
}

variable "shared_global_vnet_name" {
  description = "Name of the shared global VNet"
  type        = string
}

variable "shared_global_resource_group_name" {
  description = "Name of the shared global resource group"
  type        = string
}

variable "app_gateway_public_ip_address" {
  description = "Public IP address of the shared Application Gateway"
  type        = string
}

variable "shared_global_app_gateway_id" {
  description = "Resource ID of the shared Application Gateway (from shared-global state). Empty disables AppGW alerts in this env."
  type        = string
  default     = ""
}

variable "app_gateway_hostname" {
  description = "Hostname for the dev environment (e.g., ismd.oha03.dia.gov.cz)"
  type        = string
  default     = "" # Empty for now - uses IP until DNS is working
}

variable "frontend_app_name" {
  description = "Name of the frontend application"
  type        = string
  default     = "ismd-validator-frontend"
}

variable "backend_app_name" {
  description = "Name of the backend application"
  type        = string
  default     = "ismd-validator-backend"
}

variable "tool_frontend_app_name" {
  description = "Name of the tool frontend application"
  type        = string
  default     = "ismd-tool-frontend"
}

variable "tool_backend_app_name" {
  description = "Name of the tool backend application"
  type        = string
  default     = "ismd-tool-backend"
}

# Tool Database & Fuseki Configuration
variable "admin_allowed_ips" {
  description = "Operator/admin public IP(s) allowed direct access to the Tool Postgres server. Set via TF_VAR_admin_allowed_ips in .env.<env>."
  type        = list(string)
  default     = []
}

variable "tool_postgres_url" {
  description = "JDBC URL for Tool PostgreSQL"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_postgres_user" {
  description = "Tool PostgreSQL username"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_postgres_password" {
  description = "Tool PostgreSQL password"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_fuseki_url" {
  description = "URL for Tool Fuseki"
  type        = string
  default     = ""
}

variable "tool_nextauth_secret" {
  description = "NextAuth.js secret for Tool frontend"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_base_path" {
  description = "Optional base path prefix for tool app routes (e.g. /popisujeme). Use empty string for root deployment."
  type        = string
  default     = "/popisujeme"
}

variable "tool_site_status" {
  description = "Frontend gating mode for the Tool app: 'live', 'coming_soon', or 'maintenance'."
  type        = string
  default     = "live"
}

variable "validator_site_status" {
  description = "Frontend gating mode for the Validator app: 'live', 'coming_soon', or 'maintenance'."
  type        = string
  default     = "live"
}

variable "tool_site_preview_secret" {
  description = "Bypass secret for the Tool app's Coming Soon / Maintenance gate. Empty disables the bypass."
  type        = string
  sensitive   = true
  default     = ""
}

variable "validator_site_preview_secret" {
  description = "Bypass secret for the Validator app's Coming Soon / Maintenance gate. Empty disables the bypass."
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_deploy_keycloak" {
  description = "Whether to deploy Keycloak in tool apps"
  type        = bool
  default     = true
}

variable "tool_enable_caais" {
  description = "Whether to enable CAAIS integration for Keycloak"
  type        = bool
  default     = true
}

variable "tool_keycloak_image" {
  description = "Base image for Keycloak container app (custom ISMD image: stock Keycloak + baked login theme)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-tool-keycloak-dev"
}

variable "tool_keycloak_image_tag" {
  description = "Tag for Keycloak container app image (CI publishes latest + 0.0.1-<sha>)"
  type        = string
  default     = "latest"
}

variable "tool_keycloak_app_name" {
  description = "Base name for Keycloak container app"
  type        = string
  default     = "ismd-tool-keycloak"
}

variable "tool_keycloak_admin_user" {
  description = "Keycloak admin username"
  type        = string
  default     = "admin"
}

variable "tool_keycloak_admin_password" {
  description = "Keycloak admin password"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_keycloak_hostname" {
  description = "Optional Keycloak hostname for admin and public endpoints"
  type        = string
  default     = ""
}

variable "tool_keycloak_realm" {
  description = "Keycloak realm used by tool apps"
  type        = string
  default     = "ismd"
}

variable "tool_keycloak_issuer_uri" {
  description = "Optional explicit Keycloak issuer URI override"
  type        = string
  default     = ""
}

variable "tool_keycloak_client_id" {
  description = "OIDC client ID used by tool apps"
  type        = string
  default     = "ismd-app"
}

variable "tool_keycloak_idp_hint" {
  description = "Keycloak IdP alias to redirect straight to (e.g. \"caais\"), skipping the Keycloak login page. Empty shows the Keycloak page."
  type        = string
  default     = ""
}

variable "tool_keycloak_acr_values" {
  description = "Level of Assurance requested on the authorization request (e.g. \"loalow\"). Forwarded by Keycloak to the upstream IdP. Empty sends nothing."
  type        = string
  default     = ""
}

variable "tool_keycloak_nia_enabled" {
  description = "Show the NIA login button in the tool frontend. Flip together with enable_nia in keycloak-config."
  type        = bool
  default     = false
}

variable "tool_keycloak_client_secret" {
  description = "OIDC client secret used by tool apps"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tool_caais_client_id" {
  description = "CAAIS client ID configured in Keycloak"
  type        = string
  default     = ""
}

variable "tool_caais_p12_kv_secret_id" {
  description = "KV secret id in ismd-kv-<env> yielding the base64 CAAIS client PKCS12 — normally the auto-exposed secret of the CAAIS KV Certificate object. Empty = CAAIS mTLS keystore not yet wired."
  type        = string
  default     = ""
}

variable "tool_caais_keystore_password_kv_secret_id" {
  description = "KV secret id for the CAAIS PKCS12 keystore password."
  type        = string
  default     = ""
}

variable "tool_nia_p12_kv_secret_id" {
  description = "KV secret id yielding the base64 PKCS12 of the certificate registered with NIA (field 12). Empty = NIA keystore not rendered."
  type        = string
  default     = ""
}

variable "tool_nia_keystore_password_kv_secret_id" {
  description = "KV secret id for the NIA PKCS12 re-wrap password."
  type        = string
  default     = ""
}


variable "tool_nkd_sparql_endpoint" {
  description = <<-EOT
    NKD SPARQL endpoint for the tool backend (NKD_SPARQL_ENDPOINT). One target per
    environment: pod-develop for DEV, pod-test for TEST, data.gov.cz for PROD.
    Empty falls back to the image default (production NKD). Keep the path segment
    percent-encoded (slovn%C3%ADky).
  EOT
  type        = string
  default     = ""
}

variable "tool_nkod_sparql_endpoint" {
  description = <<-EOT
    NKOD catalogue SPARQL endpoint for the tool backend (NKOD_SPARQL_ENDPOINT).
    Not the NKD vocabulary endpoint: this one serves dcat:Dataset records. One
    target per environment: pod-develop for DEV, pod-test for TEST, data.gov.cz
    for PROD.
  EOT
  type        = string
  default     = ""
}

variable "tool_app_insights_kv_secret_id" {
  description = "Class A pilot: versionless KV secret id for the tool backend's app-insights connection string. Empty keeps the inline value; set (e.g. https://ismd-kv-dev.vault.azure.net/secrets/app-insights-connection-string) to pull from Key Vault. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_backend_db_user" {
  description = "Dedicated Postgres LOGIN role for the tool backend (e.g. ismd_tool_app). Empty = admin login. Set via .env.dev after db/user-separation Phase 1."
  type        = string
  default     = ""
}

variable "tool_keycloak_db_user" {
  description = "Dedicated Postgres LOGIN role for Keycloak (e.g. ismd_keycloak_app). Empty = admin login. Cut over last. Set via .env.dev after db/user-separation Phase 1."
  type        = string
  default     = ""
}

variable "ai_db_user" {
  description = "Postgres LOGIN role for the AI app. Defaults to the admin login; set to 'ismd_ai_app' after db/user-separation Phase 1. Set via .env.dev."
  type        = string
  default     = "ismdadmin"
}

variable "tool_postgres_password_kv_secret_id" {
  description = "Class A: versionless KV secret id for the tool backend's postgres password (e.g. https://ismd-kv-dev.vault.azure.net/secrets/postgres-password). Empty = inline value. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_keycloak_client_secret_kv_secret_id" {
  description = "Class A: versionless KV secret id for the tool backend's keycloak client secret (e.g. https://ismd-kv-dev.vault.azure.net/secrets/keycloak-client-secret). Empty = inline value. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_esbirka_api_key_kv_secret_id" {
  description = "Versionless KV secret id for the shared e-Sbirka REST API key in ismd-kv-global. Empty leaves ESBIRKA_API_KEY unset."
  type        = string
  default     = ""
}

variable "tool_fuseki_password_kv_secret_id" {
  description = "Versionless KV secret id of the Fuseki basic-auth password in the per-env vault. Empty = open Fuseki, no backend credentials."
  type        = string
  default     = ""
}

variable "tool_fuseki_auth_enforced" {
  description = "Fuseki enforces the login (needs tool_fuseki_password_kv_secret_id, backend deployed with it first). Creates a Fuseki revision."
  type        = bool
  default     = false
}

variable "tool_fuseki_lock_handover" {
  description = "Probe Fuseki on the image's lock-handover health endpoint and give it 120 s to shut down, so a rollout no longer deadlocks on the TDB2 lock. Needs a Fuseki image with fuseki-supervise.sh. Creates a Fuseki revision."
  type        = bool
  default     = false
}

variable "tool_frontend_app_insights_kv_secret_id" {
  description = "Class A: KV secret id for the tool frontend's app-insights connection string. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_frontend_nextauth_secret_kv_secret_id" {
  description = "Class A: KV secret id for the tool frontend's NextAuth secret. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_frontend_keycloak_client_secret_kv_secret_id" {
  description = "Class A: KV secret id for the tool frontend's keycloak client secret. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_frontend_site_preview_secret_kv_secret_id" {
  description = "Class A: KV secret id for the tool frontend's site-preview secret. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "validator_backend_app_insights_kv_secret_id" {
  description = "Class A: KV secret id for the validator backend's app-insights connection string. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "validator_frontend_app_insights_kv_secret_id" {
  description = "Class A: KV secret id for the validator frontend's app-insights connection string. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "validator_frontend_site_preview_secret_kv_secret_id" {
  description = "Class A: KV secret id for the validator frontend's site-preview secret. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_keycloak_admin_password_kv_secret_id" {
  description = "Class A: KV secret id for the keycloak admin password. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_keycloak_db_password_kv_secret_id" {
  description = "Class A: KV secret id for the keycloak DB password (point at the same postgres-password secret when deploy_postgres). Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "tool_keycloak_app_insights_kv_secret_id" {
  description = "Class A: KV secret id for the keycloak container's app-insights connection string. Empty = inline. Set via .env.<env>."
  type        = string
  default     = ""
}

variable "additional_cors_origins" {
  description = "List of additional CORS origins to allow"
  type        = list(string)
  default     = []
}

variable "keyvault_operator_object_ids" {
  description = "Entra object ids granted data-plane secret management (Get/List/Set/Delete/Recover) on the per-env Key Vault, so operators can seed/rotate secret values via CLI. Set via TF_VAR_keyvault_operator_object_ids in the gitignored .env.<env>; never commit personal principal ids. Empty = vault created with no operator policy."
  type        = list(string)
  default     = []
}

variable "deploy_tool_apps" {
  description = "Whether to deploy Tool apps (set to false to deploy only Validator)"
  type        = bool
  default     = true
}

# --- AI apps (ismd-ai semantic modeling assistant) -----------------------
# Internal-only Spring Boot service. Its Postgres DB lives on the tool's server,
# so deploy_ai_apps requires deploy_tool_apps.

variable "deploy_ai_apps" {
  description = "Whether to deploy the AI apps (ismd-ai). Requires deploy_tool_apps."
  type        = bool
  default     = false
}

variable "ai_resource_group_name" {
  description = "Resource group for the AI container app"
  type        = string
  default     = "ismd-ai-dev"
}

variable "ai_backend_app_name" {
  description = "Base name of the AI backend container app"
  type        = string
  default     = "ismd-ai"
}

variable "ai_backend_image" {
  description = "Base container image URL for the AI backend (without tag)"
  type        = string
  default     = "ghcr.io/datagov-cz/ismd-ai-dev"
}

variable "ai_backend_image_tag" {
  description = "Tag for the AI backend container image"
  type        = string
  default     = "latest"
}

variable "ai_app_environment" {
  description = "AI app environment mode: 'development' disables OIDC and returns mock suggestions; 'production' requires Keycloak JWTs and calls the LLM."
  type        = string
  default     = "development"
}

variable "ai_tokens_max_allowed_per_day" {
  description = "Daily output-token budget per user in the AI service. Raise deliberately."
  type        = number
  default     = 1000
}

variable "ai_llm_enabled" {
  description = "Enable LLM calls in the AI service. Keep false until the API key secret is seeded."
  type        = bool
  default     = false
}

variable "ai_llm_provider" {
  description = "LLM provider: OPENAI | AZURE_OPENAI | OPENAI_COMPATIBLE | ANTHROPIC | GOOGLE | MISTRAL | COHERE | OLLAMA"
  type        = string
  default     = "OPENAI"
}

variable "ai_llm_endpoint_url" {
  description = <<-EOT
    LLM endpoint URL; selects which AI host this env targets. Empty = provider default.
    For AZURE_OPENAI the app speaks the Responses API and sends the deployment name in
    the request body, so the URL carries no {model} and no api-version:
    https://<host>.openai.azure.com/openai/v1/responses
  EOT
  type        = string
  default     = ""
}

variable "ai_llm_model" {
  description = "LLM model name. For AZURE_OPENAI this is the *deployment* name, sent in the request body, e.g. gpt-4o-mini-dev."
  type        = string
  default     = "gpt-4o-mini"
}

variable "ai_llm_api_key" {
  description = "Inline LLM API key (used only while ai_llm_api_key_kv_secret_id is empty)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "ai_llm_api_key_kv_secret_id" {
  description = "Key Vault secret id for the LLM API key (empty = inline value). Two-phase Class A cutover."
  type        = string
  default     = ""
}

# Azure OpenAI (Foundry) — see ai_foundry.tf.

variable "deploy_ai_foundry" {
  description = "Create the Azure OpenAI account + deployment for this env. Pay-per-token: costs nothing until tokens are consumed."
  type        = bool
  default     = false
}

variable "ai_foundry_location" {
  description = "Region for the Azure OpenAI account. Not var.location — model and deployment-type availability is per region; check with `az cognitiveservices model list -l <region>`."
  type        = string
  default     = "swedencentral"
}

variable "ai_foundry_deployment_name" {
  description = "Deployment name. This is what ismd-ai sends as ai_llm_model for AZURE_OPENAI, not the underlying model id."
  type        = string
  default     = "gpt-4o-mini-dev"
}

variable "ai_foundry_model_name" {
  description = "Underlying model id to deploy."
  type        = string
  default     = "gpt-4o-mini"
}

variable "ai_foundry_model_version" {
  description = "Model version. Must be offered for the chosen SKU in ai_foundry_location."
  type        = string
  default     = "2024-07-18"
}

variable "ai_foundry_deployment_sku" {
  description = "Deployment type. Standard family only — pay-per-token, zero cost at rest."
  type        = string
  default     = "DataZoneStandard"

  validation {
    condition     = contains(["Standard", "GlobalStandard", "DataZoneStandard"], var.ai_foundry_deployment_sku)
    error_message = "Only pay-per-token SKUs are allowed. *ProvisionedManaged bills hourly from creation and must not be set here."
  }
}

variable "ai_foundry_deployment_capacity" {
  description = "Quota in thousands of tokens per minute (TPM). The real spend ceiling once ai_llm_enabled is true — the app's daily token cap only meters output tokens."
  type        = number
  default     = 10
}

variable "ai_app_insights_kv_secret_id" {
  description = "Key Vault secret id for the AI App Insights connection string (empty = inline value)"
  type        = string
  default     = ""
}

variable "ai_postgres_password_kv_secret_id" {
  description = <<-EOT
    Key Vault secret id for the AI app's Postgres password (empty = inline value).
    Class A two-phase: leave empty for the first apply so the ai_kv identity + its
    vault grant get created, then set to tool_postgres_password_kv_secret_id and
    re-apply to flip to the KV reference.
  EOT
  type        = string
  default     = ""
}

# GHCR pull auth — ismd-ai is the only private app repo, so its package is private
# and needs a read:packages PAT. All empty = anonymous pull (public package).

variable "ai_ghcr_username" {
  description = "GitHub username/bot account owning the read:packages PAT"
  type        = string
  default     = ""
}

variable "ai_ghcr_token" {
  description = "Inline GHCR PAT with read:packages (used only while ai_ghcr_token_kv_secret_id is empty)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "ai_ghcr_token_kv_secret_id" {
  description = "Key Vault secret id for the GHCR PAT (empty = inline value)"
  type        = string
  default     = ""
}

variable "validator_use_bff" {
  description = "True if the deployed validator frontend image supports the BFF pattern (server-side BE_URL)."
  type        = bool
  default     = false
}

variable "pg_backup_encryption_key" {
  description = "Passphrase for logical-backup dump encryption, from ismd-kv-<env>/pg-backup-encryption-key via terraw."
  type        = string
  sensitive   = true
  default     = ""
}

variable "dev_enabled" {
  description = "Dev on/off switch: true = running, false = apps at 0 replicas, uptime probe off, alert notifications suppressed. shared-global empties the dev gateway pools from the same value."
  type        = bool
  default     = null

  validation {
    condition     = var.dev_enabled != null
    error_message = "dev_enabled is unset. Run through terraw, which reads it from ismd-kv-dev/dev-enabled, or export TF_VAR_dev_enabled=true|false."
  }
}

variable "pg_backup_postgres_password_kv_secret_id" {
  description = <<-EOT
    Key Vault secret id of the admin password for the backup job (empty = inline value).
    Two-phase: leave empty for the first apply so the backup_kv identity + its vault
    grant get created, then set and re-apply to flip to the KV reference.
  EOT
  type        = string
  default     = ""
}

variable "pg_backup_encryption_key_kv_secret_id" {
  description = "Key Vault secret id of the backup encryption passphrase (empty = inline value). Same two-phase rule as pg_backup_postgres_password_kv_secret_id."
  type        = string
  default     = ""
}

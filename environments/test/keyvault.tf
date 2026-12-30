# Secret values are seeded out-of-band and never stored in state (no azurerm_key_vault_secret).
# Access-policy mode, not Azure RBAC: the operator cannot create RBAC role assignments.
# Identity grants are applied before key_vault_secret_id references are validated.

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "env" {
  name                = "ismd-kv-${var.environment}"
  resource_group_name = var.shared_resource_group_name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  rbac_authorization_enabled = false

  # A destroy soft-deletes, never hard-deletes. Irreversible once enabled.
  purge_protection_enabled   = true
  soft_delete_retention_days = var.environment == "prod" ? 90 : 7

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Component   = "Secrets"
  }

  depends_on = [module.shared]
}

resource "azurerm_monitor_diagnostic_setting" "keyvault" {
  name                       = "diag-keyvault-${var.environment}"
  target_resource_id         = azurerm_key_vault.env.id
  log_analytics_workspace_id = module.shared.shared_log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
  }
}

# Operator object ids come from the gitignored .env.<env>; never commit personal principal ids.
resource "azurerm_key_vault_access_policy" "operators" {
  for_each = toset(var.keyvault_operator_object_ids)

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = each.value

  secret_permissions = ["Get", "List", "Set", "Delete", "Recover"]

  # Consumers read certs through the auto-exposed secret path, so app identities need no cert permissions.
  certificate_permissions = ["Get", "List", "Import", "Create", "Update", "Delete", "Recover", "ManageContacts"]
}

resource "azurerm_key_vault_access_policy" "tool_backend" {
  count = var.deploy_tool_apps ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].backend_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "tool_fuseki" {
  count = var.deploy_tool_apps && var.tool_fuseki_password_kv_secret_id != "" ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].fuseki_kv_identity_principal_id

  secret_permissions = ["Get"]
}

# The e-Sbirka API key is shared by every env, so it lives in the global vault.
# A policy covers the whole vault, so Get also reaches the gateway cert's secret path.
data "azurerm_key_vault" "global" {
  name                = "ismd-kv-global"
  resource_group_name = "ismd-shared-global"
}

resource "azurerm_key_vault_access_policy" "tool_backend_global" {
  count = var.deploy_tool_apps ? 1 : 0

  key_vault_id = data.azurerm_key_vault.global.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].backend_kv_identity_principal_id

  secret_permissions = ["Get"]
}

resource "azurerm_key_vault_access_policy" "ai_backend" {
  count = var.deploy_ai_apps ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.ai_apps[0].backend_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "tool_frontend" {
  count = var.deploy_tool_apps ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].frontend_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "tool_keycloak" {
  count = var.deploy_tool_apps && var.tool_deploy_keycloak ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].keycloak_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "fuseki_backup" {
  count = var.deploy_tool_apps && var.tool_fuseki_password_kv_secret_id != "" ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.tool_apps[0].fuseki_backup_kv_identity_principal_id

  secret_permissions = ["Get"]
}

resource "azurerm_key_vault_access_policy" "pg_backup" {
  count = var.deploy_tool_apps ? 1 : 0

  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.postgres[0].backup_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "validator_backend" {
  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.validator_apps.backend_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

resource "azurerm_key_vault_access_policy" "validator_frontend" {
  key_vault_id = azurerm_key_vault.env.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.validator_apps.frontend_kv_identity_principal_id

  secret_permissions = ["Get", "List"]
}

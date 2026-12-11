# Secret values are seeded out-of-band and never stored in state (no azurerm_key_vault_secret).
# Access policies are used instead of RBAC because role assignments cannot be created.

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "global" {
  name                = "ismd-kv-global"
  resource_group_name = azurerm_resource_group.shared_global.name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  rbac_authorization_enabled = false

  # Purge protection is irreversible once enabled.
  purge_protection_enabled   = true
  soft_delete_retention_days = 90

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "Shared Global Resources"
    Component = "Secrets"
  }
}

# Operator object ids come from the gitignored env file; never commit personal principal ids.
resource "azurerm_key_vault_access_policy" "operators" {
  for_each = toset(var.keyvault_operator_object_ids)

  key_vault_id = azurerm_key_vault.global.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = each.value

  secret_permissions = ["Get", "List", "Set", "Delete", "Recover"]

  certificate_permissions = ["Get", "List", "Import", "Create", "Update", "Delete", "Recover", "ManageContacts"]
}

data "azurerm_user_assigned_identity" "appgw" {
  name                = "ismd-identity"
  resource_group_name = "ismd-asistent-test"
}

resource "azurerm_key_vault_access_policy" "appgw" {
  key_vault_id = azurerm_key_vault.global.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_user_assigned_identity.appgw.principal_id

  # The AppGW reads the cert through the secret path.
  secret_permissions      = ["Get"]
  certificate_permissions = ["Get"]
}

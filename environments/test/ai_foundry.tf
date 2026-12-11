resource "azurerm_cognitive_account" "openai" {
  count = var.deploy_ai_foundry && var.deploy_ai_apps ? 1 : 0

  name                       = "ismd-openai-${var.environment}"
  resource_group_name        = var.ai_resource_group_name
  location                   = var.ai_foundry_location
  kind                       = "AIServices"
  sku_name                   = "S0"
  project_management_enabled = true

  identity {
    type = "SystemAssigned"
  }

  custom_subdomain_name = "ismd-openai-${var.environment}"

  public_network_access_enabled = true

  local_auth_enabled = true

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Application = "AI"
    Component   = "LLM"
  }

  depends_on = [azurerm_resource_group.ai]
}

resource "azurerm_cognitive_deployment" "chat" {
  count = var.deploy_ai_foundry && var.deploy_ai_apps ? 1 : 0

  name                 = var.ai_foundry_deployment_name
  cognitive_account_id = azurerm_cognitive_account.openai[0].id

  version_upgrade_option = "OnceCurrentVersionExpired"

  model {
    format  = "OpenAI"
    name    = var.ai_foundry_model_name
    version = var.ai_foundry_model_version
  }

  sku {
    name     = var.ai_foundry_deployment_sku
    capacity = var.ai_foundry_deployment_capacity
  }
}

# The SMTP authentication principal (Entra app, role assignment, SMTP username mapping) is not
# managed here: the Terraform identity cannot create role assignments or app registrations.

locals {
  acs_enabled          = var.deploy_acs
  acs_custom_enabled   = var.deploy_acs && var.acs_enable_custom_domain
  acs_custom_associate = local.acs_custom_enabled && var.acs_custom_domain_verified
}

resource "azurerm_communication_service" "dia" {
  count               = local.acs_enabled ? 1 : 0
  name                = var.acs_name
  resource_group_name = azurerm_resource_group.shared_global.name
  data_location       = var.acs_data_location

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "Keycloak transactional email"
  }
}

resource "azurerm_email_communication_service" "dia" {
  count               = local.acs_enabled ? 1 : 0
  name                = var.acs_email_name
  resource_group_name = azurerm_resource_group.shared_global.name
  data_location       = var.acs_data_location

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "Keycloak transactional email"
  }
}

resource "azurerm_email_communication_service_domain" "managed" {
  count             = local.acs_enabled ? 1 : 0
  name              = "AzureManagedDomain"
  email_service_id  = azurerm_email_communication_service.dia[0].id
  domain_management = "AzureManaged"

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "azurerm_email_communication_service_domain" "custom" {
  count             = local.acs_custom_enabled ? 1 : 0
  name              = var.acs_custom_sender_domain
  email_service_id  = azurerm_email_communication_service.dia[0].id
  domain_management = "CustomerManaged"

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "azurerm_communication_service_email_domain_association" "managed" {
  count                    = local.acs_enabled ? 1 : 0
  communication_service_id = azurerm_communication_service.dia[0].id
  email_service_domain_id  = azurerm_email_communication_service_domain.managed[0].id
}

# Associating an unverified custom domain fails the apply, so it is gated on acs_custom_domain_verified.
resource "azurerm_communication_service_email_domain_association" "custom" {
  count                    = local.acs_custom_associate ? 1 : 0
  communication_service_id = azurerm_communication_service.dia[0].id
  email_service_domain_id  = azurerm_email_communication_service_domain.custom[0].id
}

resource "azurerm_resource_group" "shared" {
  name     = var.resource_group_name
  location = var.location

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_virtual_network" "main" {
  name                = "ismd-vnet-${var.environment}"
  address_space       = [var.vnet_address_space, var.vnet_address_space_ipv6]
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_subnet" "validator" {
  name                 = "ismd-validator-subnet-${var.environment}"
  resource_group_name  = azurerm_resource_group.shared.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.validator_subnet_address_prefix]

  delegation {
    name = "Microsoft.App.environments"
    service_delegation {
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      name    = "Microsoft.App/environments"
    }
  }
}

resource "azurerm_subnet" "shared_apps" {
  name                 = "ismd-shared-apps-subnet-${var.environment}"
  resource_group_name  = azurerm_resource_group.shared.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.tool_subnet_address_prefix]

  delegation {
    name = "Microsoft.App.environments"
    service_delegation {
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      name    = "Microsoft.App/environments"
    }
  }
}

# Not delegated: a private endpoint cannot sit in a subnet delegated to Microsoft.App/environments.
resource "azurerm_subnet" "private_endpoints" {
  count                = var.private_endpoint_subnet_address_prefix != "" ? 1 : 0
  name                 = "ismd-private-endpoints-subnet-${var.environment}"
  resource_group_name  = azurerm_resource_group.shared.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.private_endpoint_subnet_address_prefix]
}

resource "azurerm_log_analytics_workspace" "shared" {
  name                = "ismd-shared-logs-${var.environment}"
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name

  daily_quota_gb = var.log_analytics_daily_cap_gb

  # Container Apps ship logs with the workspace shared key; without local auth ingestion silently breaks,
  # and enabling it later does not repair a workspace created without it.
  local_authentication_enabled = true

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_application_insights" "shared" {
  name                = "ismd-app-insights-${var.environment}"
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name
  workspace_id        = azurerm_log_analytics_workspace.shared.id
  application_type    = "web"

  daily_data_cap_in_gb                 = var.app_insights_daily_cap_gb
  daily_data_cap_notifications_enabled = true
  retention_in_days                    = 30

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_container_app_environment" "shared" {
  name                               = "ismd-shared-environment-${var.environment}"
  location                           = azurerm_resource_group.shared.location
  resource_group_name                = azurerm_resource_group.shared.name
  log_analytics_workspace_id         = azurerm_log_analytics_workspace.shared.id
  infrastructure_subnet_id           = azurerm_subnet.shared_apps.id
  infrastructure_resource_group_name = "ME_ismd-shared-environment-${var.environment}_${azurerm_resource_group.shared.name}_${var.location}"
  internal_load_balancer_enabled     = false

  zone_redundancy_enabled = var.environment == "prod"

  lifecycle {
    prevent_destroy = true
  }

  dynamic "workload_profile" {
    for_each = var.dedicated_workload_profile ? [1] : []
    content {
      name                  = "default"
      workload_profile_type = var.workload_profile_type
      minimum_count         = var.workload_profile_min_count
      maximum_count         = var.workload_profile_max_count
    }
  }

  # Always declared: removing every workload_profile block forces a recreate, which prevent_destroy blocks.
  # Azure rejects removing the "default" profile while apps still run on it.
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

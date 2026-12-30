terraform {
  required_version = ">= 1.5.0"

  required_providers {
    keycloak = {
      source = "keycloak/keycloak"
      # Pinned exactly: 5.8.0 sends the `bruteForceStrategy` realm field, which Keycloak 24.0.2 rejects (400 on any realm update).
      # Bump only together with the Keycloak image.
      version = "5.12.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "keycloak" {
  client_id = "admin-cli"
  username  = var.tool_keycloak_admin_user
  password  = var.tool_keycloak_admin_password
  url       = var.keycloak_url
  base_path = "/popisujeme/auth"
  realm     = "master"
}

provider "azurerm" {
  subscription_id = "7d72da57-155c-4d56-883e-0e68a747e9e1"
  features {}
}

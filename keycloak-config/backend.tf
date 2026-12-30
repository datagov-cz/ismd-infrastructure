# Environments are separated by terraform workspace; do not use the default workspace for an environment.
terraform {
  backend "azurerm" {
    resource_group_name  = "ismd-shared-tfstate"
    storage_account_name = "ismdtfstate"
    container_name       = "tfstate"
    key                  = "ismd-keycloak.tfstate"
    use_azuread_auth     = true
  }
}

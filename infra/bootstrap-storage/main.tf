terraform {
  required_version = "= 1.17.3"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 5.16.0"
    }
  }
}

provider "azurerm" {
  features {}

  subscription_id = "44d80e79-9051-4a78-b819-ed7e1db15997"

  resource_provider_registrations = "none"

  # Microsoft Entra authentication for Storage operations
  storage_use_azuread = true
}

# Reference existing resource group
data "azurerm_resource_group" "project" {
  name = "RG-Birlasoft14"
}

# 1. Create ParcelPoint Storage Account
resource "azurerm_storage_account" "project" {
  name                = "parcelpointsb08"
  resource_group_name = data.azurerm_resource_group.project.name
  location            = data.azurerm_resource_group.project.location

  account_tier             = "Standard"
  account_kind             = "StorageV2"
  account_replication_type = "LRS"

  https_traffic_only_enabled = true
  min_tls_version            = "TLS1_2"

  public_network_access           = "Enabled"
  allow_nested_items_to_be_public = false

  # Disable shared-key authentication
  shared_access_key_enabled       = false
  default_to_oauth_authentication = true

  blob_properties {
    versioning_enabled = true
  }

  tags = {
    project     = "ParcelPoint"
    team        = "sb08"
    environment = "training"
    managed_by  = "Terraform"
  }
}

# 2. Terraform remote state container
resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.project.id
  container_access_type = "private"
}

# 3. Application deployment artifact container
resource "azurerm_storage_container" "artifacts" {
  name                  = "artifacts"
  storage_account_id    = azurerm_storage_account.project.id
  container_access_type = "private"
}

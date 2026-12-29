terraform {
  backend "azurerm" {
    resource_group_name  = "RG-Birlasoft14"
    storage_account_name = "parcelpointsb08"
    container_name       = "tfstate"
    key                  = "bootstrap-storage-sb08.tfstate"

    use_cli          = true
    use_azuread_auth = true

    tenant_id       = "09af093f-06a6-4805-be6d-453be6a1a85e"
    subscription_id = "44d80e79-9051-4a78-b819-ed7e1db15997"
  }
}

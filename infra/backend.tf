terraform {
  backend "azurerm" {
    resource_group_name  = "RG-Birlasoft14"
    storage_account_name = "parcelpointstatesb08"
    container_name       = "tfstate"
    key                  = "parcelpoint.tfstate"

    use_azuread_auth = true
  }
}

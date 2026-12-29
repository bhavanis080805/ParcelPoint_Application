output "storage_account_name" {
  description = "ParcelPoint Storage Account name"
  value       = azurerm_storage_account.project.name
}

output "storage_account_id" {
  description = "ParcelPoint Storage Account resource ID"
  value       = azurerm_storage_account.project.id
}

output "blob_endpoint" {
  description = "ParcelPoint Blob endpoint"
  value       = azurerm_storage_account.project.primary_blob_endpoint
}

output "tfstate_container_name" {
  description = "Terraform remote state container"
  value       = azurerm_storage_container.tfstate.name
}

output "tfstate_container_id" {
  description = "Terraform state container resource ID"
  value       = azurerm_storage_container.tfstate.id
}

output "artifacts_container_name" {
  description = "Application deployment artifact container"
  value       = azurerm_storage_container.artifacts.name
}

output "artifacts_container_id" {
  description = "Application artifact container resource ID"
  value       = azurerm_storage_container.artifacts.id
}

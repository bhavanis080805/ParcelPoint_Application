output "resource_group_name" {
  description = "Name of the existing resource group"
  value       = data.azurerm_resource_group.project.name
}

output "virtual_network_name" {
  description = "Name of the created virtual network"
  value       = azurerm_virtual_network.main.name
}

output "subnet_id" {
  description = "ID of the created subnet"
  value       = azurerm_subnet.main.id
}

output "network_interface_id" {
  description = "ID of the VM network interface"
  value       = azurerm_network_interface.main.id
}

output "vm_name" {
  description = "Name of the created Linux VM"
  value       = azurerm_linux_virtual_machine.main.name
}

output "vm_private_ip" {
  description = "Private IP address of the VM"
  value       = azurerm_network_interface.main.private_ip_address
}

output "vm_public_ip" {
  description = "Public IP address used for approved SSH access"
  value       = azurerm_public_ip.main.ip_address
}

variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Azure tenant ID"
  type        = string
}

variable "resource_group_name" {
  description = "Existing Azure resource group"
  type        = string
  default     = "RG-Birlasoft14"
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "centralindia"
}

variable "vm_name" {
  description = "Linux virtual machine name"
  type        = string
  default     = "parcelpoint-vm"
}

variable "vm_size" {
  description = "Trainer-approved VM size"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key for VM login"
  type        = string
  sensitive   = true
}

variable "admin_username" {
  description = "Linux VM administrator username"
  type        = string
  default     = "azureuser"
}

variable "subnet_address_prefix" {
  description = "VM subnet address range"
  type        = string
  default     = "10.0.1.0/24"
}

variable "vnet_address_space" {
  description = "Virtual network address range"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "Approved public IP CIDR allowed for SSH"
  type        = string
}

variable "uami_resource_id" {
  description = "Trainer-provided User Assigned Managed Identity resource ID"
  type        = string
}

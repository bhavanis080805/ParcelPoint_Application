locals {
  common_tags = {
    project     = "ParcelPoint"
    team        = "sb08"
    environment = "training"
    managed_by  = "Terraform"
  }
}

# Reference the existing resource group
data "azurerm_resource_group" "project" {
  name = var.resource_group_name
}

# 1. Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "parcelpoint-vnet"
  address_space       = [var.vnet_address_space]
  location            = data.azurerm_resource_group.project.location
  resource_group_name = data.azurerm_resource_group.project.name

  tags = local.common_tags
}

# 2. Subnet
resource "azurerm_subnet" "main" {
  name                 = "parcelpoint-subnet"
  resource_group_name  = data.azurerm_resource_group.project.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_address_prefix]
}

# 3. Network Security Group
resource "azurerm_network_security_group" "main" {
  name                = "parcelpoint-nsg"
  location            = data.azurerm_resource_group.project.location
  resource_group_name = data.azurerm_resource_group.project.name

  # Allow SSH only from approved IP and HTTP for the application.
  security_rule {
    name                       = "Allow-SSH-Approved-IP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.ssh_allowed_cidr
    destination_address_prefix = "*"
  }
  # Allow public HTTP access to the ParcelPoint application
  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
  # No public HTTP, Grafana or Prometheus access.
  # Azure's default inbound deny rule blocks other traffic.

  tags = local.common_tags
}

# 4. Standard Static Public IP
resource "azurerm_public_ip" "main" {
  name                = "parcelpoint-public-ip"
  location            = data.azurerm_resource_group.project.location
  resource_group_name = data.azurerm_resource_group.project.name

  allocation_method = "Static"
  sku               = "Standard"
  sku_tier          = "Regional"
  ip_version        = "IPv4"

  tags = local.common_tags
}

# 5. Network Interface
resource "azurerm_network_interface" "main" {
  name                = "parcelpoint-nic"
  location            = data.azurerm_resource_group.project.location
  resource_group_name = data.azurerm_resource_group.project.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.main.id
  }

  tags = local.common_tags
}

# 6. Associate NSG with Network Interface
resource "azurerm_network_interface_security_group_association" "main" {
  network_interface_id      = azurerm_network_interface.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}

# 7. Linux Virtual Machine
resource "azurerm_linux_virtual_machine" "main" {
  name                            = var.vm_name
  resource_group_name             = data.azurerm_resource_group.project.name
  location                        = data.azurerm_resource_group.project.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  custom_data                     = base64encode(file("${path.module}/../scripts/bootstrap.sh"))
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.main.id
  ]

  # SSH public key authentication
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  # Operating System Disk
  os_disk {
    name                 = "parcelpoint-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Ubuntu 24.04 LTS
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Attach trainer-provided User Assigned Managed Identity
  identity {
    type = "UserAssigned"

    identity_ids = [
      var.uami_resource_id
    ]
  }

  # Ensure NSG association exists before VM creation
  depends_on = [
    azurerm_network_interface_security_group_association.main
  ]
  lifecycle {
    ignore_changes = [
      custom_data
    ]
  }
  tags = local.common_tags
}

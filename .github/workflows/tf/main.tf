######################################################################
# Providers
######################################################################
terraform {
  required_providers {
    azurerm = {
      # https://registry.terraform.io/providers/hashicorp/azurerm/latest
      source = "hashicorp/azurerm"
      version = ">=5.16.0"
    }
  }
}

provider "azurerm" {
  features {}
  use_oidc = true
}


######################################################################
# Input variables
######################################################################
variable "location" {
  default = "eastus"
}

variable "unique_name" {
  default = null
}

variable "password" {
  sensitive = true
}


######################################################################
# Local variables
######################################################################
locals {
  resource_group_name = var.unique_name
  virtual_network_name = var.unique_name
  subnet_name = var.unique_name
  public_ip_name = var.unique_name
  network_interface_name = var.unique_name
  ip_configuration_name = var.unique_name
  network_security_group_name = var.unique_name
  security_rule_name = var.unique_name
  vm_name = var.unique_name
  admin_username = "adminuser"
}


######################################################################
# Resources
######################################################################
resource "azurerm_resource_group" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group
  name = local.resource_group_name
  location = var.location
}

resource "azurerm_virtual_network" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network
  name = local.virtual_network_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  address_space = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet
  name = local.subnet_name
  resource_group_name = azurerm_resource_group.default.name
  virtual_network_name = azurerm_virtual_network.default.name
  address_prefixes = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/public_ip
  name = local.public_ip_name
  resource_group_name = azurerm_resource_group.default.name
  location = azurerm_resource_group.default.location
  allocation_method = "Static"

  lifecycle {
    create_before_destroy = true
  }
}

resource "azurerm_network_interface" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_interface
  name = local.network_interface_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name

  ip_configuration {
    name = local.ip_configuration_name
    subnet_id = azurerm_subnet.default.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.default.id
  }
}

resource "azurerm_network_security_group" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group
  name = local.network_security_group_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  security_rule = []

}

resource "azurerm_network_security_rule" "ssh" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule
  name = local.security_rule_name
  resource_group_name = azurerm_resource_group.default.name
  network_security_group_name = azurerm_network_security_group.default.name
  priority = 100
  direction = "Inbound"
  access = "Allow"
  protocol = "Tcp"
  source_port_range = "*"
  destination_port_range = "22"
  source_address_prefix = "*"
  destination_address_prefix  = "*"
}

resource "azurerm_network_interface_security_group_association" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_interface_security_group_association
  network_interface_id = azurerm_network_interface.default.id
  network_security_group_id = azurerm_network_security_group.default.id
}

resource "azurerm_linux_virtual_machine" "cpu" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_virtual_machine
  name = local.vm_name
  resource_group_name = azurerm_resource_group.default.name
  location = azurerm_resource_group.default.location
  size = "Standard_F1als_v7"

  admin_username = local.admin_username
  admin_password = var.password
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.default.id
  ]

  os_disk {
    caching = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb = 100
  }

  source_image_reference {
    publisher = "canonical"
    offer = "ubuntu-24_04-lts"
    sku = "server"
    version = "latest"
  }
}

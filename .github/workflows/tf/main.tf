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
  features {
    key_vault {
      recover_soft_deleted_key_vaults = false
    }
  }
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


######################################################################
# Local variables
######################################################################
locals {
  resource_group_name = var.unique_name
  log_analytics_workspace_name = var.unique_name
  application_insights_name = var.unique_name
  key_vault_name = var.unique_name
  storage_account_name = replace(replace(var.unique_name, "-", ""), "_", "")
  container_registry_name = replace(replace(var.unique_name, "-", ""), "_", "")
  machine_learning_workspace_name = var.unique_name
  compute_instance_name = var.unique_name
  compute_cluster_name = var.unique_name
}


######################################################################
# Resources
######################################################################
data "azurerm_client_config" "default" {
  # It outputs client_id, tenant_id, subscription_id, object_id.
  # See https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config
}

resource "azurerm_resource_group" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group
  name = local.resource_group_name
  location = var.location
}

# resource "azurerm_log_analytics_workspace" "default" {
#   # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_workspace
#   # It is recommended to use [workspace-based Application Insights](https://learn.microsoft.com/en-us/previous-versions/azure/azure-monitor/app/convert-classic-resource),
#   # but it is fine without being based on workspace.
#   name = local.log_analytics_workspace_name
#   location = azurerm_resource_group.default.location
#   resource_group_name = azurerm_resource_group.default.name
#   sku = "PerGB2018"
# }

resource "azurerm_application_insights" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights
  name = local.application_insights_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
#   workspace_id = azurerm_log_analytics_workspace.default.id
  application_type = "web"
}

resource "azurerm_key_vault" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault
  name = local.key_vault_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  rbac_authorization_enabled = false
  sku_name = "standard"
  tenant_id = data.azurerm_client_config.default.tenant_id
  purge_protection_enabled = false
}

resource "azurerm_storage_account" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account
  name = local.storage_account_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  account_tier = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_container_registry" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/container_registry
  name = local.container_registry_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  sku = "Standard"
  admin_enabled = true
}

resource "azurerm_machine_learning_workspace" "default" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/machine_learning_workspace
  name = local.machine_learning_workspace_name
  location = azurerm_resource_group.default.location
  resource_group_name = azurerm_resource_group.default.name
  application_insights_id = azurerm_application_insights.default.id
  key_vault_id = azurerm_key_vault.default.id
  storage_account_id = azurerm_storage_account.default.id
  container_registry_id = azurerm_container_registry.default.id
  public_network_access_enabled = true

  identity {
    type = "SystemAssigned"
  }
}

# resource "azurerm_machine_learning_compute_instance" "instance" {
#   # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/machine_learning_compute_instance
#   name = local.compute_instance_name
#   machine_learning_workspace_id = azurerm_machine_learning_workspace.default.id
#   virtual_machine_size = "Standard_D2as_v4"
# }

resource "azurerm_machine_learning_compute_cluster" "cluster" {
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/machine_learning_compute_cluster
  name = local.compute_cluster_name
  location = azurerm_resource_group.default.location
  machine_learning_workspace_id = azurerm_machine_learning_workspace.default.id
  vm_priority = "Dedicated"
  vm_size = "Standard_D2as_v4"

  identity {
    type = "SystemAssigned"
  }

  scale_settings {
    min_node_count = 0
    max_node_count = 3
    scale_down_nodes_after_idle_duration = "PT1M" # 1 minutes
  }
}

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
# Data
######################################################################
data "azurerm_platform_image" "ubuntu2404" {
  # Terraform data source: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/platform_image
  # Image naming: https://ubuntu.com/azure/docs/azure-explanation/offer-plan-sku-naming-on-azure/#offer-plan-sku-naming-on-azure
  # Ubuntu image list: https://ubuntu.com/azure/docs/azure-how-to/instances/find-ubuntu-images/#find-ubuntu-images
  # Offer equals to Product ID.
  # SKU equals to Plan ID.
  # NOTE: `version = "latest"` is not a valid setting.
  location = "eastus"
  publisher = "canonical"
  offer = "ubuntu-24_04-lts"
  sku = "server"
}


######################################################################
# Outputs
######################################################################
output "image_id" {
  value = data.azurerm_platform_image.ubuntu2404.id
}

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

resource "azurerm_databricks_workspace" "lab" {
  name                        = "dbw-cdc-lab-${var.workspace_suffix}"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  sku                         = "premium"
  managed_resource_group_name = "rg-dbw-managed-cdc-lab-${var.workspace_suffix}"

  tags = var.tags
}

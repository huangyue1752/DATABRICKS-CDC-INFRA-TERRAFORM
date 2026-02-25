terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.0"
    }
  }
}

provider "azurerm" {
  features {}
}

#Databricks auth via Azure worksoace ARM id (CI/CD friendly)
provider "databricks" {
  azure_workspace_resource_id = azurerm_databricks_workspace.workspace.id
}
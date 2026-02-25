terraform {
  backend "azurerm" {
    resource_group_name  = "rg-adf-simulation-lab"
    storage_account_name = "tyleradls2026"
    container_name       = "terraform-dev-container"
    key                  = "databricks-cdc/dev.tfstate"
  }

}

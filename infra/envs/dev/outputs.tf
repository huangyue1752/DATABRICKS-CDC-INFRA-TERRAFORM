output "databricks_workspace_id" {
  value = azurerm_databricks_workspace.workspace.id
}

output "databricks_workspace_url" {
  value = azurerm_databricks_workspace.workspace.workspace_url
}
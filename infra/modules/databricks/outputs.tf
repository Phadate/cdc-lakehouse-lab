output "workspace_url" {
  value = azurerm_databricks_workspace.lab.workspace_url
}

output "workspace_id" {
  description = "Resource ID of the Databricks workspace"
  value       = azurerm_databricks_workspace.lab.id
}
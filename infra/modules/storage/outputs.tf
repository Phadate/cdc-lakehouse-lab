output "account_id" {
  value = azurerm_storage_account.this.id
}

output "account_name" {
  value = azurerm_storage_account.this.name
}

output "primary_dfs_endpoint" {
  value = azurerm_storage_account.this.primary_dfs_endpoint
}

output "container_names" {
  value = [for c in azurerm_storage_container.this : c.name]
}

output "abfss_urls" {
  description = "abfss:// root path for each container"
  value = {
    for name, c in azurerm_storage_container.this :
    name => "abfss://${c.name}@${azurerm_storage_account.this.name}.dfs.core.windows.net/"
  }
}

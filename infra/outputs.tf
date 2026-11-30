output "resource_group_name" {
  value = azurerm_resource_group.lab.name
}

output "location" {
  value = azurerm_resource_group.lab.location
}

output "storage_account_name" {
  value = module.storage.account_name
}

output "abfss_urls" {
  value = module.storage.abfss_urls
}

output "vm_public_ip" {
  value = module.compute.public_ip
}

output "ssh_command" {
  value = "ssh ${var.admin_username}@${module.compute.public_ip}"
}

output "databricks_workspace_url" {
  value = module.databricks.workspace_url
}

output "vm_public_ip" {
  value = module.compute.public_ip
}

output "ssh_command" {
  value = module.compute.ssh_command
}

output "kafka_bootstrap_servers" {
  value = module.compute.kafka_bootstrap_servers
}

output "postgres_password" {
  value     = module.compute.postgres_password
  sensitive = true
}

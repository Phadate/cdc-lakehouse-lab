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

output "vnet_id" {
  value = module.network.vnet_id
}

output "vm_subnet_id" {
  value = module.network.vm_subnet_id
}
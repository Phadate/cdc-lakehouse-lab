output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "vnet_name" {
  value = azurerm_virtual_network.this.name
}

output "vm_subnet_id" {
  value = azurerm_subnet.vm.id
}

output "vm_subnet_prefix" {
  value = var.vm_subnet_prefix
}

output "databricks_host_subnet_name" {
  value = one(azurerm_subnet.dbx_host[*].name)
}

output "databricks_container_subnet_name" {
  value = one(azurerm_subnet.dbx_container[*].name)
}

output "databricks_host_nsg_association_id" {
  value = one(azurerm_subnet_network_security_group_association.dbx_host[*].id)
}

output "databricks_container_nsg_association_id" {
  value = one(azurerm_subnet_network_security_group_association.dbx_container[*].id)
}

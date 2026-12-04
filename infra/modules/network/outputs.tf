output "subnet_id" {
  value = azurerm_subnet.vm.id
}

output "network_security_group_id" {
  value = azurerm_network_security_group.vm.id
}

output "subnet_prefix" {
  value = azurerm_subnet.vm.address_prefixes[0]
}

output "vnet_id" {
  description = "Resource ID of the virtual network"
  value       = azurerm_virtual_network.lab.id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.lab.name
}

output "vnet_address_space" {
  description = "Address space of the virtual network"
  value       = azurerm_virtual_network.lab.address_space
}
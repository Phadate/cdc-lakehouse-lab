output "subnet_id" {
  value = azurerm_subnet.vm.id
}

output "network_security_group_id" {
  value = azurerm_network_security_group.vm.id
}

output "subnet_prefix" {
  value = azurerm_subnet.vm.address_prefixes[0]
}

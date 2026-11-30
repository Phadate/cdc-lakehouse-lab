output "public_ip" {
  value = azurerm_public_ip.vm.ip_address
}

output "private_ip" {
  value = local.vm_private_ip
}

output "vm_id" {
  value = azurerm_linux_virtual_machine.lab.id
}

output "ssh_command" {
  value = "ssh ${var.admin_username}@${azurerm_public_ip.vm.ip_address}"
}

output "kafka_bootstrap_servers" {
  description = "For Databricks and anything else inside the VNet"
  value       = "${local.vm_private_ip}:9092"
}

output "postgres_user" {
  value = var.postgres_user
}

output "postgres_password" {
  value     = random_password.postgres.result
  sensitive = true
}
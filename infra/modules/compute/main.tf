terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

locals {
  path_key = try(trimspace(file(pathexpand(var.ssh_public_key_path))), "")
  public_keys = distinct(concat(
    var.ssh_public_keys,
    local.path_key != "" ? [local.path_key] : []
  ))
}

resource "azurerm_public_ip" "vm" {
  name                = "pip-vm-cdc-lab"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-vm-cdc-lab"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "primary"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm.id
  }
}

resource "azurerm_network_interface_security_group_association" "vm" {
  network_interface_id      = azurerm_network_interface.vm.id
  network_security_group_id = var.network_security_group_id
}

resource "azurerm_linux_virtual_machine" "lab" {
  name                            = "vm-cdc-lab"
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.vm.id
  ]

  dynamic "admin_ssh_key" {
    for_each = toset(local.public_keys)
    content {
      username   = var.admin_username
      public_key = admin_ssh_key.value
    }
  }

  os_disk {
    name                 = "osdisk-vm-cdc-lab"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  lifecycle {
    precondition {
      condition     = length(local.public_keys) > 0
      error_message = "At least one SSH public key is required via ssh_public_key_path or ssh_public_keys."
    }
  }
}

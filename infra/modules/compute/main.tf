terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

resource "random_password" "postgres" {
  length  = 24
  special = false # keeps the password safe inside YAML/JSON
}

locals {
  path_key = try(trimspace(file(pathexpand(var.ssh_public_key_path))), "")
  public_keys = distinct(concat(
    var.ssh_public_keys,
    local.path_key != "" ? [local.path_key] : []
  ))

  vm_private_ip = cidrhost(var.subnet_prefix, 4)

  # Only environment-specific values and secrets. Everything else lives in docker/.
  env_file = <<-EOT
    VM_PRIVATE_IP=${local.vm_private_ip}
    POSTGRES_USER=${var.postgres_user}
    POSTGRES_PASSWORD=${random_password.postgres.result}
    POSTGRES_DB=${var.postgres_db}
  EOT

  cloud_init = templatefile("${path.module}/files/cloud-init.yaml.tftpl", {
    admin_username = var.admin_username
    repo_url       = var.repo_url
    repo_ref       = var.repo_ref
    env_b64        = base64encode(local.env_file)
  })
}

resource "azurerm_public_ip" "vm" {
  name                = "pip-vm-cdc-lab"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-vm-cdc-lab"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Static"
    private_ip_address            = local.vm_private_ip
    public_ip_address_id          = azurerm_public_ip.vm.id
  }
}

resource "azurerm_linux_virtual_machine" "lab" {
  name                            = "vm-cdc-lab"
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  custom_data                     = base64encode(local.cloud_init)
  tags                            = var.tags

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
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 64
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

# Backstop to the 20-minute watcher: deallocates the VM nightly
resource "azurerm_dev_test_global_vm_shutdown_schedule" "vm" {
  virtual_machine_id    = azurerm_linux_virtual_machine.lab.id
  location              = var.location
  enabled               = true
  daily_recurrence_time = var.auto_shutdown_time
  timezone              = var.auto_shutdown_timezone

  notification_settings {
    enabled = false
  }
}
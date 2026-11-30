resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    project     = "cdc-lakehouse-lab"
    managed-by  = "terraform"
    last-active = timestamp() # starts the idle clock at deploy time
  }

  lifecycle {
    # touch-active.sh updates this tag, so Terraform must not reset it
    ignore_changes = [tags["last-active"]]
  }
}

module "storage" {
  source              = "./modules/storage"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  tags                = local.common_tags
}

module "network" {
  source              = "./modules/network"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  allowed_ssh_cidr    = var.allowed_ssh_cidr
}

module "compute" {
  source                    = "./modules/compute"
  resource_group_name       = azurerm_resource_group.lab.name
  location                  = azurerm_resource_group.lab.location
  subnet_id                 = module.network.subnet_id
  network_security_group_id = module.network.network_security_group_id
  vm_size                   = var.vm_size
  admin_username            = var.admin_username
  ssh_public_key_path       = var.ssh_public_key_path
  ssh_public_keys           = var.ssh_public_keys
}

module "databricks" {
  source              = "./modules/databricks"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  workspace_suffix    = var.workspace_suffix
  tags                = local.common_tags
}

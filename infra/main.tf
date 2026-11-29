resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    project     = "cdc-lakehouse-lab"
    managed-by  = "terraform"
    last-active = timestamp() # starts the 20-minute idle clock at deploy time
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

  name_prefix      = "cdc-lab"
  address_space    = ["10.20.0.0/16"]
  vm_subnet_prefix = "10.20.1.0/24"
  ssh_source_cidr  = var.allowed_ssh_cidr

  # Needed so Databricks clusters can reach Kafka on the VM's private IP
  enable_databricks_subnets   = true
  databricks_host_prefix      = "10.20.2.0/26"
  databricks_container_prefix = "10.20.2.64/26"

  tags = local.common_tags
}
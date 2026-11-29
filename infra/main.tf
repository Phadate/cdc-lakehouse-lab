resource "azurerm_resource_group" "lakehouse" {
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
  resource_group_name = azurerm_resource_group.lakehouse.name
  location            = azurerm_resource_group.lakehouse.location
  name_seed           = "${var.subscription_id}-${var.resource_group_name}"
  name_salt           = var.storage_name_salt
  tags                = local.common_tags
}

# Private connectivity between the Databricks-managed network and the lab network.
# Both directions are required; traffic flows only when both are Connected.

resource "azurerm_databricks_virtual_network_peering" "dbx_to_lab" {
  name                          = "dbx-to-lab"
  resource_group_name           = azurerm_resource_group.lab.name
  workspace_id                  = module.databricks.workspace_id
  remote_virtual_network_id     = module.network.vnet_id
  remote_address_space_prefixes = module.network.vnet_address_space
  allow_virtual_network_access  = true
}

resource "azurerm_virtual_network_peering" "lab_to_dbx" {
  name                         = "lab-to-dbx"
  resource_group_name          = azurerm_resource_group.lab.name
  virtual_network_name         = module.network.vnet_name
  remote_virtual_network_id    = azurerm_databricks_virtual_network_peering.dbx_to_lab.virtual_network_id
  allow_virtual_network_access = true
}

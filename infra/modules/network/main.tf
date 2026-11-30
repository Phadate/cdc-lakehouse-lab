terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0"
    }
  }
}

locals {
  databricks_delegation_actions = [
    "Microsoft.Network/virtualNetworks/subnets/join/action",
    "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
    "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
  ]
  subnet_service_endpoints = ["Microsoft.Storage"]
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.address_space
  tags                = var.tags
}

# ============ VM subnet ============
resource "azurerm_subnet" "vm" {
  name                 = "snet-vm"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.vm_subnet_prefix]

  dynamic "service_endpoint" {
    for_each = local.subnet_service_endpoints
    content {
      service = service_endpoint.value
    }
  }
}

resource "azurerm_network_security_group" "vm" {
  name                = "nsg-vm-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  dynamic "security_rule" {
    for_each = var.ssh_source_cidr == null ? [] : [var.ssh_source_cidr]
    content {
      name                       = "Allow-SSH-From-My-IP"
      priority                   = 100
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "22"
      source_address_prefix      = security_rule.value
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "vm" {
  subnet_id                 = azurerm_subnet.vm.id
  network_security_group_id = azurerm_network_security_group.vm.id
}

# ============ Databricks subnets (VNet injection) ============
resource "azurerm_network_security_group" "databricks" {
  count = var.enable_databricks_subnets ? 1 : 0

  name                = "nsg-dbx-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_subnet" "dbx_host" {
  count = var.enable_databricks_subnets ? 1 : 0

  name                 = "snet-dbx-host"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.databricks_host_prefix]

  dynamic "service_endpoint" {
    for_each = local.subnet_service_endpoints
    content {
      service = service_endpoint.value
    }
  }

  delegation {
    name = "databricks"
    service_delegation {
      name    = "Microsoft.Databricks/workspaces"
      actions = local.databricks_delegation_actions
    }
  }
}

resource "azurerm_subnet" "dbx_container" {
  count = var.enable_databricks_subnets ? 1 : 0

  name                 = "snet-dbx-container"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.databricks_container_prefix]

  dynamic "service_endpoint" {
    for_each = local.subnet_service_endpoints
    content {
      service = service_endpoint.value
    }
  }

  delegation {
    name = "databricks"
    service_delegation {
      name    = "Microsoft.Databricks/workspaces"
      actions = local.databricks_delegation_actions
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "dbx_host" {
  count = var.enable_databricks_subnets ? 1 : 0

  subnet_id                 = azurerm_subnet.dbx_host[0].id
  network_security_group_id = azurerm_network_security_group.databricks[0].id
}

resource "azurerm_subnet_network_security_group_association" "dbx_container" {
  count = var.enable_databricks_subnets ? 1 : 0

  subnet_id                 = azurerm_subnet.dbx_container[0].id
  network_security_group_id = azurerm_network_security_group.databricks[0].id
}

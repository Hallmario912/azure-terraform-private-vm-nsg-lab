locals {
  common_tags = {
    environment = "lab"
    managed_by  = "terraform"
    project     = "19"
  }
}

resource "azurerm_resource_group" "project19" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_virtual_network" "project19" {
  name                = "vnet-project19-eastus2"
  address_space       = var.vnet_address_space
  location            = azurerm_resource_group.project19.location
  resource_group_name = azurerm_resource_group.project19.name
  tags                = local.common_tags
}

resource "azurerm_subnet" "vm" {
  name                 = "snet-vm"
  resource_group_name  = azurerm_resource_group.project19.name
  virtual_network_name = azurerm_virtual_network.project19.name
  address_prefixes     = var.subnet_address_prefixes
}

resource "azurerm_network_security_group" "vm" {
  name                = "nsg-project19-eastus2"
  location            = azurerm_resource_group.project19.location
  resource_group_name = azurerm_resource_group.project19.name
  tags                = local.common_tags
}

resource "azurerm_network_security_rule" "allow_ssh_test_source" {
  name                        = "allow-ssh-test-source"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = "10.19.1.10/32"
  destination_address_prefix  = "10.19.1.4/32"
  resource_group_name         = azurerm_resource_group.project19.name
  network_security_group_name = azurerm_network_security_group.vm.name
}

resource "azurerm_network_security_rule" "deny_all_inbound" {
  name                        = "deny-all-inbound"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.project19.name
  network_security_group_name = azurerm_network_security_group.vm.name
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-project19-eastus2"
  location            = azurerm_resource_group.project19.location
  resource_group_name = azurerm_resource_group.project19.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.vm.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "vm" {
  network_interface_id      = azurerm_network_interface.vm.id
  network_security_group_id = azurerm_network_security_group.vm.id
}

resource "azurerm_linux_virtual_machine" "project19" {
  name                            = "vm-project19-eastus2"
  computer_name                   = "project19vm"
  resource_group_name             = azurerm_resource_group.project19.name
  location                        = azurerm_resource_group.project19.location
  size                            = var.vm_size
  zone                            = "2"
  admin_username                  = var.admin_username
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.vm.id]
  secure_boot_enabled             = true
  vtpm_enabled                    = true
  tags                            = local.common_tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(pathexpand(var.admin_ssh_public_key_path))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

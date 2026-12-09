output "resource_group_name" {
  description = "Resource group containing Project 19."
  value       = azurerm_resource_group.project19.name
}

output "vm_name" {
  description = "Name of the Project 19 Linux VM."
  value       = azurerm_linux_virtual_machine.project19.name
}

output "vm_private_ip_address" {
  description = "Private IP address assigned to the VM NIC."
  value       = azurerm_network_interface.vm.private_ip_address
}

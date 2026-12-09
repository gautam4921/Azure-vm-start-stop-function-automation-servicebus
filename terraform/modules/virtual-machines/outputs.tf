output "vm_name" {
  value = azurerm_linux_virtual_machine.this.name
}

output "vm_id" {
  value = azurerm_linux_virtual_machine.this.id
}

output "vm_resource_group" {
  value = azurerm_linux_virtual_machine.this.resource_group_name
}
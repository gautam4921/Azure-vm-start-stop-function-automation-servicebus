output "resource_group_name" {
  value = azurerm_resource_group.lab.name
}

output "vm_name" {
  value = module.virtual_machines.vm_name
}

output "vm_resource_group" {
  value = module.virtual_machines.vm_resource_group
}

output "servicebus_namespace" {
  value = module.servicebus.namespace_name
}

output "servicebus_queue" {
  value = module.servicebus.queue_name
}

output "function_app_name" {
  value = module.function_app.function_app_name
}

output "function_app_url" {
  value = module.function_app.function_app_url
}

output "function_app_principal_id" {
  value = module.function_app.principal_id
}
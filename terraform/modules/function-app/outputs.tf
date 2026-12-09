output "function_app_name" {
  value = azurerm_function_app_flex_consumption.this.name
}

output "function_app_id" {
  value = azurerm_function_app_flex_consumption.this.id
}

output "principal_id" {
  value = azurerm_function_app_flex_consumption.this.identity[0].principal_id
}

output "storage_account_name" {
  value = azurerm_storage_account.this.name
}

output "function_app_url" {
  value = "https://${azurerm_function_app_flex_consumption.this.name}.azurewebsites.net"
}
# Function App Storage Account

resource "azurerm_storage_account" "this" {
  name = "stvmfunc${var.name_suffix}"

  resource_group_name = var.resource_group_name
  location            = var.location

  account_tier             = "Standard"
  account_replication_type = "LRS"

  min_tls_version = "TLS1_2"

  tags = {
    Environment = "Lab"
    ManagedBy   = "Terraform"
  }
}

# Deployment container

resource "azurerm_storage_container" "deployment" {
  name                  = "function-code"
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = "private"
}

# Log Analytics Workspace

resource "azurerm_log_analytics_workspace" "this" {
  name                = "law-vm-${var.name_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name

  sku               = "PerGB2018"
  retention_in_days = 30
}

# Application Insights

resource "azurerm_application_insights" "this" {
  name                = "appi-vm-${var.name_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name

  application_type = "web"
  workspace_id     = azurerm_log_analytics_workspace.this.id
}

# Flex Consumption Plan

resource "azurerm_service_plan" "this" {
  name                = "asp-vm-${var.name_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = "Linux"
  sku_name = "FC1"
}

# Azure Function App

resource "azurerm_function_app_flex_consumption" "this" {
  name                = "func-vm-lab-${var.name_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location

  service_plan_id = azurerm_service_plan.this.id

  storage_container_type = "blobContainer"

  storage_container_endpoint = "${azurerm_storage_account.this.primary_blob_endpoint}${azurerm_storage_container.deployment.name}"

  # Lab configuration: connection string for Function host/deployment storage.
  # Service Bus and VM access use Managed Identity separately.
  storage_authentication_type = "StorageAccountConnectionString"
  storage_access_key          = azurerm_storage_account.this.primary_access_key

  runtime_name    = "python"
  runtime_version = "3.11"

  maximum_instance_count = 2
  instance_memory_in_mb  = 2048

  identity {
    type = "SystemAssigned"
  }

  app_settings = {
    "ServiceBusConnection__fullyQualifiedNamespace" = "${var.servicebus_namespace_name}.servicebus.windows.net"

    "AZURE_SUBSCRIPTION_ID" = var.subscription_id

    "ALLOWED_VM_RESOURCE_GROUP" = var.target_vm_resource_group

    "ALLOWED_VM_NAMES" = join(",", var.target_vm_names)
  }

  site_config {
    application_insights_connection_string = azurerm_application_insights.this.connection_string
  }

  https_only = true

  tags = {
    Environment = "Lab"
    Project     = "VM-Automation"
    ManagedBy   = "Terraform"
  }
}
resource "random_string" "suffix" {
  length  = 6
  upper   = false
  lower   = true
  numeric = true
  special = false
}

resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Environment = "Lab"
    Project     = "VM-Automation"
    ManagedBy   = "Terraform"
  }
}

module "servicebus" {
  source = "./modules/servicebus"

  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location

  namespace_name = "sb-vm-lab-${random_string.suffix.result}"
  queue_name     = "vm-automation-queue"
}

module "virtual_machines" {
  source = "./modules/virtual-machines"

  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location

  vm_name        = var.vm_name
  vm_size        = var.vm_size
  admin_username = var.admin_username
  ssh_public_key = var.ssh_public_key
}

module "function_app" {
  source = "./modules/function-app"

  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location

  name_suffix = random_string.suffix.result

  servicebus_namespace_name = module.servicebus.namespace_name

  subscription_id = var.subscription_id

  target_vm_resource_group = azurerm_resource_group.lab.name
  target_vm_names          = [module.virtual_machines.vm_name]
}

## Service Bus Receiver permission 
resource "azurerm_role_assignment" "function_servicebus_receiver" {
  scope = module.servicebus.namespace_id

  role_definition_name = "Azure Service Bus Data Receiver"

  principal_id   = module.function_app.principal_id
  principal_type = "ServicePrincipal"
}
# Get current Azure subscription
data "azurerm_subscription" "current" {}

# Custom role for VM Start/Stop
resource "azurerm_role_definition" "vm_start_stop_operator" {
  name        = "VM Start Stop Operator Lab"
  scope       = data.azurerm_subscription.current.id
  description = "Allows Azure Function to start and deallocate lab VMs."

  permissions {
    actions = [
      "Microsoft.Compute/virtualMachines/read",
      "Microsoft.Compute/virtualMachines/instanceView/read",
      "Microsoft.Compute/virtualMachines/start/action",
      "Microsoft.Compute/virtualMachines/deallocate/action"
    ]

    not_actions = []
  }

  assignable_scopes = [
    data.azurerm_subscription.current.id
  ]
}

# Assign custom role to Function App Managed Identity
resource "azurerm_role_assignment" "function_vm_operator" {
  scope              = azurerm_resource_group.lab.id
  role_definition_id = azurerm_role_definition.vm_start_stop_operator.role_definition_resource_id
  principal_id       = module.function_app.principal_id
  principal_type     = "ServicePrincipal"
}
## Allow Azure DevOps to send messages and deploy code
resource "azurerm_role_assignment" "pipeline_servicebus_sender" {
  count = var.pipeline_service_principal_object_id == null ? 0 : 1

  scope = module.servicebus.namespace_id

  role_definition_name = "Azure Service Bus Data Sender"

  principal_id   = var.pipeline_service_principal_object_id
  principal_type = "ServicePrincipal"
}

resource "azurerm_role_assignment" "pipeline_function_deployer" {
  count = var.pipeline_service_principal_object_id == null ? 0 : 1

  scope = module.function_app.function_app_id

  role_definition_name = "Website Contributor"

  principal_id   = var.pipeline_service_principal_object_id
  principal_type = "ServicePrincipal"
}

## pipeline identity Reader at the lab resource group scope.
/*
resource "azurerm_role_assignment" "pipeline_resource_group_reader" {
  count = var.pipeline_service_principal_object_id == null ? 0 : 1

  scope = azurerm_resource_group.lab.id

  role_definition_name = "Reader"

  principal_id   = var.pipeline_service_principal_object_id
  principal_type = "ServicePrincipal"
}
*/

import json
import logging
import os

import azure.functions as func

from azure.identity import DefaultAzureCredential
from azure.mgmt.compute import ComputeManagementClient


app = func.FunctionApp()


@app.service_bus_queue_trigger(
    arg_name="message",
    queue_name="vm-automation-queue",
    connection="ServiceBusConnection"
)
def process_vm_command(message: func.ServiceBusMessage):

    logging.info("Received VM automation message.")

    try:
        # Parse the Service Bus message
        payload = json.loads(
            message.get_body().decode("utf-8")
        )

        vm_name = payload["vm_name"]
        resource_group = payload["resource_group"]
        operation = payload["operation"].lower()

        # Validate the requested target
        allowed_rg = os.environ["ALLOWED_VM_RESOURCE_GROUP"]

        allowed_vms = {
            item.strip().lower()
            for item in os.environ["ALLOWED_VM_NAMES"].split(",")
            if item.strip()
        }

        if resource_group.lower() != allowed_rg.lower():
            raise ValueError("Unauthorized resource group.")

        if vm_name.lower() not in allowed_vms:
            raise ValueError("Unauthorized VM.")

        if operation not in ["start", "stop"]:
            raise ValueError("Invalid VM operation.")

        # Authenticate using Managed Identity in Azure.
        # DefaultAzureCredential also supports Azure CLI locally.
        credential = DefaultAzureCredential()

        subscription_id = os.environ["AZURE_SUBSCRIPTION_ID"]

        compute_client = ComputeManagementClient(
            credential,
            subscription_id
        )

        # Read VM power state
        instance_view = compute_client.virtual_machines.instance_view(
            resource_group,
            vm_name
        )

        power_state = "unknown"

        for status in instance_view.statuses or []:
            if status.code and status.code.startswith("PowerState/"):
                power_state = status.code.split("/")[-1].lower()
                break

        logging.info(
            "VM=%s State=%s Operation=%s",
            vm_name,
            power_state,
            operation
        )

        if operation == "start":

            if power_state == "running":
                logging.info("VM is already running.")
                return

            logging.info("Starting VM %s", vm_name)

            poller = compute_client.virtual_machines.begin_start(
                resource_group,
                vm_name
            )

            poller.result()

            logging.info("VM started successfully.")

        elif operation == "stop":

            if power_state == "deallocated":
                logging.info("VM is already deallocated.")
                return

            logging.info("Deallocating VM %s", vm_name)

            poller = compute_client.virtual_machines.begin_deallocate(
                resource_group,
                vm_name
            )

            poller.result()

            logging.info("VM deallocated successfully.")

    except Exception:
        logging.exception("VM automation failed.")
        raise

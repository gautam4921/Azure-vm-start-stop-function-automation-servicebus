import json
import os
import uuid

from azure.identity import AzureCliCredential
from azure.servicebus import ServiceBusClient, ServiceBusMessage


namespace = os.environ["SERVICEBUS_NAMESPACE"]

queue_name = os.getenv(
    "SERVICEBUS_QUEUE_NAME",
    "vm-automation-queue"
)

vm_name = os.environ["VM_NAME"]
resource_group = os.environ["VM_RESOURCE_GROUP"]
operation = os.environ["VM_OPERATION"].lower()

if operation not in ("start", "stop"):
    raise ValueError("Operation must be start or stop.")

payload = {
    "request_id": str(uuid.uuid4()),
    "vm_name": vm_name,
    "resource_group": resource_group,
    "operation": operation,
    "requested_by": os.getenv("REQUESTED_BY", "Azure DevOps")
}

# Reuse the authenticated Azure CLI session
credential = AzureCliCredential()

client = ServiceBusClient(
    fully_qualified_namespace=(
        f"{namespace}.servicebus.windows.net"
    ),
    credential=credential
)

with client:
    sender = client.get_queue_sender(
        queue_name=queue_name
    )

    with sender:
        message = ServiceBusMessage(
            json.dumps(payload),
            content_type="application/json",
            message_id=payload["request_id"]
        )

        sender.send_messages(message)

print("VM request successfully submitted to Service Bus.")
print(json.dumps(payload, indent=2))

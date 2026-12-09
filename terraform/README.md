## 2. Create an SSH key (Windows PowerShell)
To execute Below Command follow these steps first 
Step 1: Check whether the SSH folder exists
Run in PowerShell:
Test-Path "$env:USERPROFILE\.ssh"
If it returns true or yes , 
Step 2: Generate a new SSH key
Execute:
If you do not already have an SSH key pair:
ssh-keygen -t rsa -b 4096 -C "azure-sb-terraform"
```powershell
ssh-keygen -t rsa -b 4096 -C "azure-sb-terraform"
Enter file in which to save the key:
C:\Users\Gautam\.ssh\id_rsa
Press Enter
You can set a passphrase or leave it empty. # Leave it empty 
Display your RSA public key
Get-Content $env:USERPROFILE\.ssh\id_rsa.pub


Option 2: If you haven't created the service connection
You can create the identity independently using Azure CLI.

Run:
az login

az ad sp create-for-rbac `
  --name "sp-azure-vm-automation-lab" `
  --skip-assignment `
  --query "{ClientID:appId,ObjectID:id}" `
  -o json

This creates a Microsoft Entra application and service principal without requiring your Terraform resource group.

Save both IDs.

Then create an Azure DevOps service connection using:
- Project Settings
- Service Connections
- New Service Connection
- Azure Resource Manager
- Service Principal (manual)
For a new setup, I recommend Workload Identity Federation rather than creating a client secret, where supported.

## Other option 
Find the service connection's Client ID
In Azure DevOps:
1. Open Project Settings.
2. Select Service connections.
3. Open sc-azure-vm-automation.
4. Select Edit or Manage Service Principal (the exact option depends on the connection type).
5. Find the Application (Client) ID.
Copy that Client ID.
Retrieve the Service Principal Object ID
Open PowerShell and run:
$clientId = "<YOUR-APPLICATION-CLIENT-ID>"
example : 
PS C:\Users\Gautam> $clientId = "2a91f66b-b2e8-44ee-9b25-XXXXXXXXX"
PS C:\Users\Gautam> az ad sp show --id $clientId `
>>   --query "{ClientID:appId,ObjectID:id,Name:displayName}" `
>>   -o json
{
  "ClientID": "2a91f66b-b2e8-44ee-9b25-XXXXXXXXX",
  "Name": "Azure-vm-start-stop-automat-Azure-vm-start-stop-vm-auto-6a98496c-3e58-4877-b4e5-XXXXXXXXX",
  "ObjectID": "8e094fbb-d214-4008-aba2-XXXXXXXXX"
}

## Run these commands from your project root:
cd D:\Azure-paas-lab\Azure-vm-start-stop-function-automation-servicebus


Deploy the Function code
First, test the Python code locally for syntax errors:
cd D:\Azure-vm-start-stop-function-automation

# Install Azure Function dependencies
python -m pip install -r function-app\requirements.txt

# Install Service Bus sender dependencies
python -m pip install -r scripts\requirements.txt

Verify installation
python -m pip show azure-functions
python -m pip show azure-servicebus
python -m pip show azure-identity

All three packages should display their installed versions.
For this lab, use the Python 3.11 environment we planned for the Azure Functions runtime. Create a virtual environment from Python 3.11 and install both requirements files into it to avoid version compatibility issues.
Run in powershell 
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1

python -m pip install -r function-app\requirements.txt
python -m pip install -r scripts\requirements.txt

Now deploy the code to the Function App created by Terraform.
Get its name automatically:
cd terraform

$functionAppName = terraform output -raw function_app_name

$rgName = terraform output -raw resource_group_name

Deploy: to function app azure 

cd ..\function-app

func azure functionapp publish $functionAppName --python
For Python on Flex Consumption, remote build is important. It ensures the dependencies are built for the Linux Function environment rather than copied from your Windows machine.

Check that the Function was discovered:
az functionapp function list `
  --resource-group $rgName `
  --name $functionAppName `
  --output table

Output provided:
(.venv) PS D:\Azure-paas-lab\Azure-vm-start-stop-function-automation-servicebus\function-app> az functionapp function list `
>>   --resource-group $rgName `
>>   --name $functionAppName `
>>   --output table
Href                                                                             IsDisabled    Language    Location     Name                                   ResourceGroup    ScriptHref
-------------------------------------------------------------------------------  ------------  ----------  -----------  -------------------------------------  ---------------  ----------------------------------------------------------------------------------------
https://func-vm-lab-p819wi.azurewebsites.net/admin/functions/process_vm_command  False         python      South India  func-vm-lab-p819wi/process_vm_command  rg-vm-sb-lab     https://func-vm-lab-p819wi.azurewebsites.net/admin/vfs/home/site/wwwroot/function_app.py  

At this point, the Function should be listening to the Service Bus queue.

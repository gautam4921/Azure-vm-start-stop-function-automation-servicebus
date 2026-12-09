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

Check the role assignments:
az role assignment list `
  --resource-group rg-vm-sb-lab `
  --output table

 Create azure-pipelines.yml
The pipeline parameters let you choose the VM and the operation when you click Run Pipeline.  
Create the pipeline in Azure DevOps
1. Push your repository to Azure Repos.
2. Open Pipelines.
3. Select New Pipeline.
4. Select Azure Repos Git.
5. Select your repository.
6. Choose Existing Azure Pipelines YAML file.
7. Select /azure-pipelines.yml.
8. Save and run.
Make sure the pipeline is authorized to use sc-azure-vm-automation.

The Azure DevOps service connection must use the identity whose object ID you passed into Terraform. It needs:
- Reader on rg-vm-sb-lab.
- Azure Service Bus Data Sender on the namespace.
- Website Contributor on the Function App.
It does not need VM Start/Stop permission.

Verify the infrastructure
Run:
cd terraform

terraform output

Verify the VM:
az vm show `
  --resource-group rg-vm-sb-lab `
  --name vm-sb-lab-01 `
  --output table

Verify the Function App:
$functionApp = terraform output -raw function_app_name

az functionapp show `
  --resource-group rg-vm-sb-lab `
  --name $functionApp `
  --output table

Check the Function App identity  

az functionapp identity show `
  --resource-group rg-vm-sb-lab `
  --name $functionApp `
  --output json
Confirm that the system-assigned identity is enabled and has a principal ID.

Run the Azure DevOps pipeline to stop the VM
Open your pipeline and click Run Pipeline.
You should see the parameters:
Example pipeline parameters
Virtual Machine Name: vm-sb-lab-01

VM Resource Group: rg-vm-sb-lab

VM Operation :stop

Run the pipeline.
Expected sender output:
Finding Terraform-created Function App...

Function App: func-vm-lab-xxxxxx

Finding Service Bus namespace...

Namespace: sb-vm-lab-xxxxxx

Deploying Function App...

Sending message to Service Bus...

VM request successfully submitted to Service Bus.

## Check Azure Function logs
Open Azure Portal:
1. Open your lab Function App.
2. Select Functions.
3. Open process_vm_command.
4. Select Monitor.
5. Check the execution logs.
Expected logs:
Received VM automation message.

VM=vm-sb-lab-01
State=running
Operation=stop

Deallocating VM vm-sb-lab-01

VM deallocated successfully.
The Function runs independently after the pipeline has sent the message.

## Verify VM state
Run this from PowerShell:

az vm get-instance-view `
  --resource-group rg-vm-sb-lab `
  --name vm-sb-lab-01 `
  --query "instanceView.statuses[?starts_with(code, 'PowerState/')].displayStatus" `
  -o tsv

 Expected result:  VM deallocated

## Now the pipeline has run and vm is been deallocated ,How do i start the vm 
Follow these steps.
Step 1. Open Azure DevOps pipeline
1. Open your Azure DevOps project.
2. Go to Pipelines → Pipelines.
3. Select your VM automation pipeline.
4. Click Run pipeline.

Step 2. Select pipeline parameters
You should see parameters similar to these:
Parameter	Value
vmName	vm-sb-lab-01
vmResourceGroup	rg-vm-sb-lab
operation	start 
![alt text](image.png)

![alt text](image-1.png)

![alt text](image-2.png)

Verify VM power state
Open PowerShell and execute:

az vm get-instance-view `
  --resource-group rg-vm-sb-lab `
  --name vm-sb-lab-01 `
  --query "instanceView.statuses[?starts_with(code, 'PowerState/')].displayStatus" `
  -o tsv

## One question ,I have created a readme.md in my repo locally and i put the observations in it ,so what happens when i push this updates to github,will the vm automattically shutdown/start.....will the pipeline automatically triggers  

No. Pushing an updated README.md to GitHub will not automatically start or stop your Azure VM with your current pipeline configuration.
our current pipeline configuration
In the pipeline we created, you have:
trigger: none
pr: none

This means:
- trigger: none – no automatic pipeline execution when code is pushed.
- pr: none – no automatic pipeline execution when a pull request is created.
- You must manually run the pipeline from Azure DevOps.
Therefore, even if you push changes to:
- README.md
- function_app.py
- requirements.txt
- Terraform files
the pipeline will not automatically run.

## Error while deleting terraform resource 
Verify the existing Reader assignment
Run this command:
az role assignment show `
  --ids "/subscriptions/cd6208f9-14cc-4d2d-a201-43ec9eeda060/resourceGroups/rg-vm-sb-lab/providers/Microsoft.Authorization/roleAssignments/04373ac0-e3d5-88f7-b00a-c77451ba9d04" `
  -o json

If Azure returns RoleAssignmentNotFound, the Reader assignment is no longer present.
Azure DevOps identity already has Contributor access at the lab resource group, the additional Reader assignment is redundant.
If Step 2 confirms that the Reader assignment is absent, you can remove its stale Terraform state entry:  

terraform state rm 'azurerm_role_assignment.pipeline_resource_group_reader[0]'
Then remove or comment out the corresponding pipeline_resource_group_reader resource block in main.tf.

Recreate the custom role
After the verification and state correction:
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
Review the plan before applying.

Do not remove the existing Contributor assignment. Do not run terraform destroy.
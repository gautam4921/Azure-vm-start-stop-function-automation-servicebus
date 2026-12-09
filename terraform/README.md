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
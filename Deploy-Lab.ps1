# Deploy-Lab.ps1
param(
    [string]$ConfigPath = "$PSScriptRoot\config\lab.json",
    [string]$BicepPath = "$PSScriptRoot\bicep\main.bicep"
)

$ErrorActionPreference = 'Stop'

# 1. Read Config
if (-not (Test-Path $ConfigPath)) { throw "Config file not found: $ConfigPath" }
$lab = Get-Content $ConfigPath -Raw | ConvertFrom-Json

$location = $lab.location
$rgName = $lab.resourceGroup
$adminPassword = $lab.fortigate.adminPassword

if ([string]::IsNullOrWhiteSpace($adminPassword)) {
    $adminPassword = Read-Host "Enter Admin Password for Lab VMs (secure)" -AsSecureString
    # Convert back to plain text for az cli (simplified for lab use)
    $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($adminPassword)
    $adminPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($BSTR)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)
}

Write-Host "Deploying Lab to RG: $rgName in $location..." -ForegroundColor Cyan

# 2. Check Az Login
$acc = az account show -o json | ConvertFrom-Json
Write-Host "Using subscription: $($acc.name) ($($acc.id))" -ForegroundColor Gray

# 3. Deploy
$deploymentName = "fgt-lab-deploy-" + (Get-Date -Format "yyyyMMdd-HHmmss")

Write-Host "Starting Bicep deployment... (this may take 10-15 minutes)" -ForegroundColor Cyan

az deployment sub create `
    --name $deploymentName `
    --location $location `
    --template-file $BicepPath `
    --parameters resourceGroupName=$rgName location=$location adminPassword=$adminPassword `
    -o table

if ($LASTEXITCODE -eq 0) {
    Write-Host "Deployment Successful!" -ForegroundColor Green
    
    # Fetch Outputs
    $outputs = az deployment sub show --name $deploymentName --query properties.outputs -o json | ConvertFrom-Json
    
    Write-Host "`n--- LAB DETAILS ---" -ForegroundColor White
    Write-Host "FGT Public IP: $($outputs.fgtPublicIp.value)"
    Write-Host "FGT GUI URL:   $($outputs.loginUrl.value)"
    Write-Host "Admin User:    $($outputs.adminUsername.value)"
    Write-Host "Admin Pass:    (hidden)"
    Write-Host "-------------------"
}
else {
    Write-Error "Deployment failed. Check Azure Portal or logs above."
}

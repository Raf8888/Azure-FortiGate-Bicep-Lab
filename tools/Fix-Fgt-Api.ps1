# Fix-Fgt-Api.ps1
param(
    [string]$FgtIp = "108.142.251.122",
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

# Disable SSL Validation
if ([System.Environment]::Version.Major -ge 6) { $SkipCert = @{ SkipCertificateCheck = $true } } else { [System.Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }; $SkipCert = @{} }

$Session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$loginUrl = "https://$FgtIp/logincheck"
$body = @{ username = $Username; secretkey = $Password }

Write-Host "Logging in..." -ForegroundColor Cyan
try { Invoke-RestMethod -Uri $loginUrl -Method Post -Body $body -SessionVariable 'Session' @SkipCert } catch { exit 1 }

$baseUrl = "https://$FgtIp/api/v2/cmdb/vpn.ssl.web/portal/tunnel-access"

# 1. Enable Split Tunneling (Just in case)
Write-Host "Ensuring Split Tunneling is Enabled..."
$mainBody = @{ "split-tunneling" = "enable" }
Invoke-RestMethod -Uri $baseUrl -Method Put -Body ($mainBody | ConvertTo-Json) -WebSession $Session @SkipCert -ContentType "application/json"

# 2. Cleanup 'all' (catch-all) if exists
$routingUrl = "$baseUrl/split-tunneling-routing-address"
try {
    Write-Host "Removing confusing 'all' route..."
    Invoke-RestMethod -Uri "$routingUrl/all" -Method Delete -WebSession $Session @SkipCert
}
catch { Write-Host "Entry 'all' not found or already deleted." -ForegroundColor DarkGray }

# 3. Add Azure Hub
$hubBody = @{
    name   = "azure-hub"
    subnet = "10.200.0.0 255.255.0.0"
}
try {
    Write-Host "Adding Azure Hub Route..."
    Invoke-RestMethod -Uri $routingUrl -Method Post -Body ($hubBody | ConvertTo-Json) -WebSession $Session @SkipCert -ContentType "application/json"
}
catch { 
    Write-Host "Failed to add azure-hub (might exist). Updating..." 
    try { Invoke-RestMethod -Uri "$routingUrl/azure-hub" -Method Put -Body ($hubBody | ConvertTo-Json) -WebSession $Session @SkipCert -ContentType "application/json" } catch {}
}

# 4. Add Azure Spoke
$spokeBody = @{
    name   = "azure-spoke"
    subnet = "10.201.0.0 255.255.0.0"
}
try {
    Write-Host "Adding Azure Spoke Route..."
    Invoke-RestMethod -Uri $routingUrl -Method Post -Body ($spokeBody | ConvertTo-Json) -WebSession $Session @SkipCert -ContentType "application/json"
}
catch { 
    Write-Host "Failed to add azure-spoke (might exist). Updating..." 
    try { Invoke-RestMethod -Uri "$routingUrl/azure-spoke" -Method Put -Body ($spokeBody | ConvertTo-Json) -WebSession $Session @SkipCert -ContentType "application/json" } catch {}
}

Write-Host "Fix Applied Successfully." -ForegroundColor Green

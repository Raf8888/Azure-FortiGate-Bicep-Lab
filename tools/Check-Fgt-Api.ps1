# Check-Fgt-Api.ps1
param(
    [string]$FgtIp = "108.142.251.122",
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

# 1. Disable SSL Validation (for self-signed cert)
if ([System.Environment]::Version.Major -ge 6) {
    # PowerShell Core / 6+
    $SkipCert = @{ SkipCertificateCheck = $true }
}
else {
    # Windows PowerShell 5.1
    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }
    $SkipCert = @{}
}

$Session = New-Object Microsoft.PowerShell.Commands.WebRequestSession

# 2. Login
$loginUrl = "https://$FgtIp/logincheck"
$body = @{
    username  = $Username
    secretkey = $Password
}

try {
    Write-Host "Logging in to API..." -ForegroundColor Cyan
    $loginResp = Invoke-RestMethod -Uri $loginUrl -Method Post -Body $body -SessionVariable 'Session' @SkipCert
    # FGT returns '1' in body on text response, or cookie handling does the rest.
}
catch {
    Write-Error "Login failed: $_"
    exit 1
}

# 3. Get VPN Portal Config
$apiUrl = "https://$FgtIp/api/v2/cmdb/vpn.ssl.web/portal/tunnel-access"
try {
    Write-Host "Fetching VPN Portal Config..." -ForegroundColor Cyan
    $config = Invoke-RestMethod -Uri $apiUrl -Method Get -WebSession $Session @SkipCert
    
    # Output critical fields
    $results = $config.results[0]
    
    Write-Host "`n--- Current Config ---" -ForegroundColor Green
    Write-Host "Split Tunneling: $($results.'split-tunneling')"
    
    $routing = $results.'split-tunneling-routing-address'
    Write-Host "Routing Addresses:"
    $routing | Format-Table -AutoSize
    
    if ($results.'split-tunneling' -eq 'enable' -and ($routing | Where-Object { $_.name -match 'azure' })) {
        Write-Host "STATUS: Split Tunneling appears ENABLED." -ForegroundColor Green
    }
    else {
        Write-Host "STATUS: Split Tunneling appears DISABLED or MISCONFIGURED." -ForegroundColor Red
    }
}
catch {
    Write-Error "Failed to get config: $_"
    Write-Host "Response: $($_.ErrorDetails.Message)"
}

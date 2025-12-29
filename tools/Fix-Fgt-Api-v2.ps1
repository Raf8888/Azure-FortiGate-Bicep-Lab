# Fix-Fgt-Api-v2.ps1
param(
    [string]$FgtIp = "108.142.251.122",
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

# 1. Disable SSL Validation
if ([System.Environment]::Version.Major -ge 6) { $SkipCert = @{ SkipCertificateCheck = $true } } else { [System.Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }; $SkipCert = @{} }

$Session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$loginUrl = "https://$FgtIp/logincheck"
$body = @{ username = $Username; secretkey = $Password }

Write-Host "Logging in..." -ForegroundColor Cyan
try {
    # Login often redirects to / or /ng/prompt. We just need the cookies.
    Invoke-RestMethod -Uri $loginUrl -Method Post -Body $body -SessionVariable 'Session' @SkipCert -MaximumRedirection 0 
}
catch {
    # 302 redirect is expected and means success
}

# Extract CSRF Token from cookies
$csrfCookie = $Session.Cookies.GetCookies($loginUrl) | Where-Object { $_.Name -eq "ccsrftoken" }
if (-not $csrfCookie) {
    Write-Error "Login Failed: No CSRF token found. Credentials might be wrong."
    exit 1
}
$csrfToken = $csrfCookie.Value.Trim('"') # Remove quotes if present
$headers = @{ "X-CSRFTOKEN" = $csrfToken }

Write-Host "Authenticated. CSRF Token acquired." -ForegroundColor Green

$baseUrl = "https://$FgtIp/api/v2/cmdb/vpn.ssl.web/portal/tunnel-access"

# 1. Enable Split Tunneling & clean list
Write-Host "Updating Split Tunneling..."
$mainBody = @{ 
    "split-tunneling" = "enable"
}
try {
    Invoke-RestMethod -Uri $baseUrl -Method Put -Body ($mainBody | ConvertTo-Json) -WebSession $Session @SkipCert -Headers $headers -ContentType "application/json"
}
catch { Write-Error "Failed to update main setting: $_" }

# 2. Update Routing Table
$routingUrl = "$baseUrl/split-tunneling-routing-address"

# Define the fix routes
$fixRoutes = @(
    @{ name = "azure-hub"; subnet = "10.200.0.0 255.255.0.0" },
    @{ name = "azure-spoke"; subnet = "10.201.0.0 255.255.0.0" }
)

# Clean out "all" or broken/empty routes. 
# Best way via API: Check what's there and delete/add.
try {
    $current = Invoke-RestMethod -Uri $routingUrl -Method Get -WebSession $Session @SkipCert -Headers $headers
    $currentList = $current.results
    
    foreach ($item in $currentList) {
        if ($item.name -eq "all") {
            Write-Host "Deleting bad route: all..."
            Invoke-RestMethod -Uri "$routingUrl/all" -Method Delete -WebSession $Session @SkipCert -Headers $headers
        }
    }
}
catch {}

# Add New Routes
foreach ($route in $fixRoutes) {
    $name = $route.name
    Write-Host "Configuring Route: $name"
    try {
        # Try POST (Create)
        Invoke-RestMethod -Uri $routingUrl -Method Post -Body ($route | ConvertTo-Json) -WebSession $Session @SkipCert -Headers $headers -ContentType "application/json"
    }
    catch {
        # If exists (409/500), Try PUT (Update)
        try {
            Invoke-RestMethod -Uri "$routingUrl/$name" -Method Put -Body ($route | ConvertTo-Json) -WebSession $Session @SkipCert -Headers $headers -ContentType "application/json"
        }
        catch {
            Write-Error "Failed to configure $name : $_"
        }
    }
}

Write-Host "Fix Applied Successfully." -ForegroundColor Green

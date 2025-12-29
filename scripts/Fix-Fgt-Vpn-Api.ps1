$FgtIp = "108.142.251.122"
$Username = "fgtadmin"
$Password = "LabNet!2025xY"
$BaseUrl = "https://$FgtIp"

# Disable SSL Certificate Validation
add-type @"
    using System.Net;
    using System.Security.Cryptography.X509Certificates;
    public class TrustAllCertsPolicy : ICertificatePolicy {
        public bool CheckValidationResult(
            ServicePoint srvPoint, X509Certificate certificate,
            WebRequest request, int certificateProblem) {
            return true;
        }
    }
"@
[System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

# 1. Authenticate
$LoginUrl = "$BaseUrl/logincheck"
$Body = @{
    username  = $Username
    secretkey = $Password
}

try {
    Write-Host "Authenticating to $FgtIp..."
    $Response = Invoke-RestMethod -Uri $LoginUrl -Method Post -Body $Body -SessionVariable FgtSession
    
    # 2. Add Authentication Rule - Specific Endpoint
    # Attempting to POST to the child table directly.
    $AuthRuleUrl = "$BaseUrl/api/v2/cmdb/vpn.ssl/settings/authentication-rule"
    
    $Payload = @{
        "group"          = @(@{"name" = "SSL_VPN_Group" })
        "portal"         = "full-access"
        "source-address" = @(@{"name" = "all" })
    }
    
    Write-Host "Applying Authentication Rule via POST to $AuthRuleUrl..."
    $JsonPayload = $Payload | ConvertTo-Json -Depth 5
    $Update = Invoke-RestMethod -Uri $AuthRuleUrl -Method Post -Body $JsonPayload -ContentType "application/json" -WebSession $FgtSession
    
    Write-Host "Update Result:"
    Write-Host ($Update | ConvertTo-Json -Depth 2)
    
}
catch {
    Write-Error "Error communicating with FortiGate: $_"
    if ($_.Exception.Response) {
        $Reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        Write-Error "Response details: $($Reader.ReadToEnd())"
    }
}

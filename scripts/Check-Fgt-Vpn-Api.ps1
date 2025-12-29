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
    # FortiGate returns a cookie in the session
    
    # 2. Query VPN Settings
    $VpnSettingsUrl = "$BaseUrl/api/v2/cmdb/vpn.ssl/settings"
    Write-Host "Querying VPN Settings..."
    $VpnSettings = Invoke-RestMethod -Uri $VpnSettingsUrl -Method Get -WebSession $FgtSession
    
    Write-Host "VPN Configuration Status:"
    Write-Host "-------------------------"
    if ($VpnSettings.results) {
        Write-Host "Status: $($VpnSettings.results.status)"
        Write-Host "Port: $($VpnSettings.results.port)"
        Write-Host "Server Cert: $($VpnSettings.results.servercert)"
        Write-Host "Source Interface: $($VpnSettings.results.'source-interface' | ForEach-Object { $_.name })"
        Write-Host "Tunnel IP Ranges: $($VpnSettings.results.'tunnel-ip-pools' | ForEach-Object { $_.name })"
        
        # Check source addresses
        $SourceAddr = $VpnSettings.results.'source-address'
        if ($SourceAddr) {
            Write-Host "Allowed Source Addresses: $($SourceAddr | ForEach-Object { $_.name })"
        }
        else {
            Write-Host "Allowed Source Addresses: All (No restriction)"
        }

        # 4. Check Authentication Rules (inside settings)
        Write-Host "`nAuthentication Rules (from vpn.ssl/settings):"
        Write-Host "---------------------------------------------"
        $AuthRules = $VpnSettings.results.'authentication-rule'
        if ($AuthRules) {
            $AuthRules | ForEach-Object {
                Write-Host "Groups: $($_.group | ForEach-Object {$_.name}) | Users: $($_.users | ForEach-Object {$_.name}) | Portal: $($_.portal)"
            }
        }
        else {
            Write-Host "WARNING: No authentication rules found in vpn.ssl/settings!"
        }
    }
    else {
        Write-Host "Error: No results found in response."
        Write-Host ($VpnSettings | ConvertTo-Json -Depth 5)
    }

    # 3. Query Firewall Policies (filtering for SSL VPN)
    $PolicyUrl = "$BaseUrl/api/v2/cmdb/firewall/policy"
    Write-Host "`nQuerying Firewall Policies..."
    $Policies = Invoke-RestMethod -Uri $PolicyUrl -Method Get -WebSession $FgtSession
    $VpnPolicies = $Policies.results | Where-Object { $_.srcintf.name -eq "ssl.root" }

    Write-Host "`nFirewall Policies (srcintf=ssl.root):"
    Write-Host "-------------------------------------"
    if ($VpnPolicies) {
        $VpnPolicies | ForEach-Object {
            Write-Host "ID: $($_.policyid) | Name: $($_.name) | Action: $($_.action) | DstIntf: $($_.dstintf | ForEach-Object {$_.name}) | SrcAddr: $($_.srcaddr | ForEach-Object {$_.name}) | DstAddr: $($_.dstaddr | ForEach-Object {$_.name})"
        }
    }
    else {
        Write-Host "WARNING: No firewall policies found with srcintf=ssl.root!"
    }
    
    # 5. Check User Groups
    $GroupUrl = "$BaseUrl/api/v2/cmdb/user/group"
    Write-Host "`nQuerying User Groups..."
    $Groups = Invoke-RestMethod -Uri $GroupUrl -Method Get -WebSession $FgtSession
    if ($Groups.results) {
        $Groups.results | ForEach-Object {
            Write-Host "Group: $($_.name) | Members: $($_.member | ForEach-Object {$_.name})"
        }
    }
    
    # 6. Check Local Users
    $UserUrl = "$BaseUrl/api/v2/cmdb/user/local"
    Write-Host "`nQuerying Local Users..."
    $Users = Invoke-RestMethod -Uri $UserUrl -Method Get -WebSession $FgtSession
    if ($Users.results) {
        $Users.results | ForEach-Object {
            Write-Host "User: $($_.name) | Status: $($_.status)"
        }
    }

}
catch {
    Write-Error "Error communicating with FortiGate: $_"
    if ($_.Exception.Response) {
        $Reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        Write-Error "Response details: $($Reader.ReadToEnd())"
    }
}

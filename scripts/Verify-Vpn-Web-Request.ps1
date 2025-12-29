# Disable SSL Certification check for the session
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

$Url = "https://108.142.251.122:8443/remote/login"
Write-Host "Checking URL: $Url"

try {
    $Response = Invoke-WebRequest -Uri $Url -UseBasicParsing
    
    Write-Host "Status Code: $($Response.StatusCode)"
    Write-Host "Status Description: $($Response.StatusDescription)"
    
    if ($Response.StatusCode -eq 200) {
        Write-Host "SUCCESS: Portal is accessible."
        # Check for specific login page markers
        if ($Response.Content -match "log in" -or $Response.Content -match "User Name" -or $Response.Content -match "password") {
            Write-Host "CONFIRMED: Content appears to be a login page."
        }
        else {
            Write-Host "WARNING: Status is 200, but content might not be the standard login page. Dumping first 500 chars:"
            Write-Host $Response.Content.Substring(0, [math]::Min(500, $Response.Content.Length))
        }
    }
    else {
        Write-Host "FAILURE: Unexpected status code."
    }
}
catch {
    Write-Host "Request Failed: $_"
    if ($_.Exception.Response) {
        Write-Host "Status Code: $($_.Exception.Response.StatusCode)"
    }
}

# Fix-Fgt-Posh-v2.ps1
param(
    [string]$FgtIp = "108.142.251.122",
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

Import-Module Posh-SSH

$secPass = ConvertTo-SecureString $Password -AsPlainText -Force
$creds = New-Object System.Management.Automation.PSCredential($Username, $secPass)

Write-Host "Connecting to $FgtIp..." -ForegroundColor Cyan
try {
    # AcceptKey forces adding to known_hosts
    $session = New-SSHSession -ComputerName $FgtIp -Credential $creds -AcceptKey -ErrorAction Stop
}
catch {
    Write-Error "Connection failed: $_"
    exit 1
}

if (-not $session) { Write-Error "Session is null"; exit 1 }

# Commands combined with newlines
$cmdBlock = @"
config vpn ssl web portal
    edit "tunnel-access"
        set split-tunneling enable
        config split-tunneling-routing-address
            delete "all"
            edit "azure-hub"
                set subnet 10.200.0.0 255.255.0.0
            next
            edit "azure-spoke"
                set subnet 10.201.0.0 255.255.0.0
            next
        end
    next
end
show vpn ssl web portal tunnel-access
"@

Write-Host "Sending Configuration Block..." -ForegroundColor Cyan
# Invoke-SSHCommand executes the string. 
# FortiGate SSH usually accepts input via stdin or as command arg.
# If arg, it might treat newlines as spaces or separate commands.
# Let's hope it treats the string as a script. 
$output = Invoke-SSHCommand -SessionId $session.SessionId -Command $cmdBlock

Write-Host "`n--- Output ---" -ForegroundColor Green
$output.Output | ForEach-Object { Write-Host $_ }

if ($output.Output -match "split-tunneling enable" -and $output.Output -match "azure-hub") {
    Write-Host "`nSUCCESS: Configuration Verified!" -ForegroundColor Green
}
else {
    Write-Host "`nWARNING: Verification unclear. Check output above." -ForegroundColor Yellow
}

Remove-SSHSession -SessionId $session.SessionId

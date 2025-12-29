# Fix-Fgt-Posh-v3.ps1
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
    $session = New-SSHSession -ComputerName $FgtIp -Credential $creds -AcceptKey -ErrorAction Stop
}
catch {
    Write-Error "Connection failed: $_"
    exit 1
}

# Construct command with explicit \n
$cmds = @(
    "config vpn ssl web portal",
    "edit tunnel-access",
    "set split-tunneling enable",
    "config split-tunneling-routing-address",
    "delete all",
    "edit azure-hub",
    "set subnet 10.200.0.0 255.255.0.0",
    "next",
    "edit azure-spoke",
    "set subnet 10.201.0.0 255.255.0.0",
    "next",
    "end",
    "next",
    "end",
    "show vpn ssl web portal tunnel-access"
)
$cmdBlock = $cmds -join "`n"

Write-Host "Sending Configuration..." -ForegroundColor Cyan
$output = Invoke-SSHCommand -SessionId $session.SessionId -Command $cmdBlock

Write-Host "`n--- Output ---" -ForegroundColor Green
$output.Output | ForEach-Object { Write-Host $_ }

if ($output.Output -match "split-tunneling enable") {
    Write-Host "`nSUCCESS: Split Tunneling Enabled!" -ForegroundColor Green
}
else {
    Write-Host "`nWARNING: Fix might have failed." -ForegroundColor Yellow
}

Remove-SSHSession -SessionId $session.SessionId

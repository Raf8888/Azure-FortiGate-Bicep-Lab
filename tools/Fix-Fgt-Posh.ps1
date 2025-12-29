# Fix-Fgt-Posh.ps1
param(
    [string]$FgtIp = "108.142.251.122",
    [string]$Username = "fgtadmin",
    [string]$Password = "LabNet!2025xY"
)

Import-Module Posh-SSH

$secPass = ConvertTo-SecureString $Password -AsPlainText -Force
$creds = New-Object System.Management.Automation.PSCredential($Username, $secPass)

Write-Host "Connecting to $FgtIp..." -ForegroundColor Cyan

# 1. Connect
try {
    $session = New-SSHSession -ComputerName $FgtIp -Credential $creds -AcceptKey -ErrorAction Stop
}
catch {
    Write-Error "Connection failed: $_"
    exit 1
}

# 2. Define Commands
$cmds = @(
    "config vpn ssl web portal",
    "edit ""tunnel-access""",
    "set split-tunneling enable",
    "config split-tunneling-routing-address",
    "delete ""all""",
    "edit ""azure-hub""",
    "set subnet 10.200.0.0 255.255.0.0",
    "next",
    "edit ""azure-spoke""",
    "set subnet 10.201.0.0 255.255.0.0",
    "next",
    "end",
    "next",
    "end"
)

# 3. Execute
Write-Host "Applying Fix..." -ForegroundColor Cyan
foreach ($cmd in $cmds) {
    # Invoke-SSHCommand is non-interactive shell, equivalent to exec. 
    # FGT CLI is stateful. We need a shell stream or chained commands?
    # Invoke-SSHCommand runs a command and exits. FGT config mode requires state.
    # SOLUTION: With Posh-SSH, use New-SSHShellStream for interactive state.
}

$stream = New-SSHShellStream -SSHSession $session -TerminalName "vt100" -Cols 1000 -Rows 1000

# Read initial banner
$initial = $stream.Read() 
Write-Host $initial

# Send commands
foreach ($cmd in $cmds) {
    $stream.WriteLine($cmd)
    Start-Sleep -Milliseconds 200
    # Optional: Read output to check for errors
    # $out = $stream.Read()
}

# Verify
$stream.WriteLine("show vpn ssl web portal tunnel-access")
Start-Sleep -Seconds 2
$finalConfig = $stream.Read()

Write-Host "`n--- Verification Output ---" -ForegroundColor Green
Write-Host $finalConfig

$session | Remove-SSHSession
Write-Host "Done."

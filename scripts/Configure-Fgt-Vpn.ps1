param(
    [string]$FgtPublicIp,
    [string]$AdminPassword
)

if (-not $FgtPublicIp) {
    # Try to load from lab.json or recent output if not provided
    $FgtPublicIp = Read-Host "Enter FortiGate Public IP"
}
if (-not $AdminPassword) {
    $AdminPassword = Read-Host "Enter Admin Password" -AsSecureString
    $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($AdminPassword)
    $AdminPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($BSTR)
}

# Commands to configure SSL VPN
$commands = @(
    'config system global',
    'set admintimeout 480',
    'end',
    
    # 1. Create VPN User
    'config user local',
    'edit "vpnuser"',
    'set type password',
    'set passwd "VpnUser123!"',
    'next',
    'end',
    
    # 2. Add to Group
    'config user group',
    'edit "SSL_VPN_Group"',
    'set member "vpnuser"',
    'next',
    'end',

    # 3. Configure IP Pool for Clients
    'config firewall address',
    'edit "SSL_VPN_POOL"',
    'set type iprange',
    'set start-ip 10.210.1.1',
    'set end-ip 10.210.1.10',
    'next',
    'end',

    # 4. Configure Portal
    'config vpn ssl web portal',
    'edit "tunnel-access"',
    'set tunnel-mode enable',
    'set ip-pools "SSL_VPN_POOL"',
    'set split-tunneling enable',
    'config split-tunneling-routing-address',
    'edit "all"',
    'set subnet 0.0.0.0 0.0.0.0',
    'next',
    'end',
    'next',
    'end',

    # 5. Configure VPN Settings
    'config vpn ssl settings',
    'set servercert "Fortinet_Factory"',
    'set tunnel-ip-pools "SSL_VPN_POOL"',
    'set source-interface "port1"',
    'set source-address "all"', 
    'set default-portal "tunnel-access"',
    'set port 8443',
    'end',

    # 6. Firewall Policy (VPN -> LAN/WAN)
    'config firewall policy',
    'edit 2',
    'set name "SSL-VPN-to-LAN"',
    'set srcintf "ssl.root"',
    'set dstintf "port2"',
    'set srcaddr "all"',
    'set dstaddr "all"',
    'set groups "SSL_VPN_Group"',
    'set action accept',
    'set schedule "always"',
    'set service "ALL"',
    'set nat enable',
    'next',
    'end'
)

# Construct command string
$cmdString = $commands -join "`n"

Write-Host "Connecting to $FgtPublicIp to configure SSL VPN..." -ForegroundColor Cyan

# Use plink (Putty Link) or ssh if available. assuming OpenSSH client is installed on Win10+
# Requires non-interactive password handling or user intervention. 
# For simplicity in this lab, we'll try standard ssh with assumption user might need to type password OR use a library if installed., 
# But standard ssh doesn't accept password payload easily. 
# We'll use a trick or just ask user to run commands manually if automation fails?
# BETTER: Use Posh-SSH if available, or just instruct user. 
# FALLBACK: We'll echo instructions, OR try to use 'sshpass' if evident, but unlikely on Windows.
# STRATEGY: We will dump the config to a file and tell the user to paste it, OR try `ssh user@host "cmds"` but FGT prompt is tricky.

Write-Warning "Auto-SSH from PowerShell is tricky without modules. creating 'vpn_config.txt' for you to copy-paste."
$cmdString | Out-File -FilePath "$PSScriptRoot\vpn_config_commands.txt" -Encoding ASCII

Write-Host "Configuration saved to: $PSScriptRoot\vpn_config_commands.txt" -ForegroundColor Green
Write-Host "Please SSH into the firewall ($FgtPublicIp) and paste these commands."
Write-Host "ssh fgtadmin@$FgtPublicIp"


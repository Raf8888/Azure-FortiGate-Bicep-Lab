Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122" # Site A
$RemoteGateway = "98.71.74.113" # Site B Public IP
$Psk = "Fortinet123!"

$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to Site A ($FgtIp)..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Configuring IPsec..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        # 1. Phase 1
        Send-Cmd "config vpn ipsec phase1-interface"
        Send-Cmd "edit to_site_b"
        Send-Cmd "set interface port1"
        Send-Cmd "set ike-version 2"
        Send-Cmd "set peertype any"
        Send-Cmd "set net-device disable"
        Send-Cmd "set proposal aes128-sha256"
        Send-Cmd "set dhgrp 14"
        Send-Cmd "set remote-gw $RemoteGateway"
        Send-Cmd "set psksecret $Psk"
        Send-Cmd "next"
        Send-Cmd "end"
        
        # 2. Phase 2
        Send-Cmd "config vpn ipsec phase2-interface"
        Send-Cmd "edit to_site_b"
        Send-Cmd "set phase1name to_site_b"
        Send-Cmd "set proposal aes128-sha256"
        Send-Cmd "set dhgrp 14"
        Send-Cmd "set auto-negotiate enable"
        Send-Cmd "next"
        Send-Cmd "end"
        
        # 3. Routes (To Site B Hub 10.210.0.0/16 and Spoke 10.211.0.0/16)
        Send-Cmd "config router static"
        Send-Cmd "edit 3"
        Send-Cmd "set dst 10.210.0.0 255.255.0.0"
        Send-Cmd "set device to_site_b"
        Send-Cmd "next"
        Send-Cmd "edit 4"
        Send-Cmd "set dst 10.211.0.0 255.255.0.0"
        Send-Cmd "set device to_site_b"
        Send-Cmd "next"
        Send-Cmd "end"
        
        # 4. Firewall Policies (Allow All for Lab Simplicity)
        # S2S -> LAN (port2)
        Send-Cmd "config firewall policy"
        Send-Cmd "edit 3"
        Send-Cmd "set name S2S-Inbound"
        Send-Cmd "set srcintf to_site_b"
        Send-Cmd "set dstintf port2"
        Send-Cmd "set action accept"
        Send-Cmd "set srcaddr all"
        Send-Cmd "set dstaddr all"
        Send-Cmd "set schedule always"
        Send-Cmd "set service ALL"
        Send-Cmd "next"
        
        # LAN (port2) -> S2S
        Send-Cmd "edit 4"
        Send-Cmd "set name S2S-Outbound"
        Send-Cmd "set srcintf port2"
        Send-Cmd "set dstintf to_site_b"
        Send-Cmd "set action accept"
        Send-Cmd "set srcaddr all"
        Send-Cmd "set dstaddr all"
        Send-Cmd "set schedule always"
        Send-Cmd "set service ALL"
        Send-Cmd "next"
        Send-Cmd "end"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Site A Configured."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

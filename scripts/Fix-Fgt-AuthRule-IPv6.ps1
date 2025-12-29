Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Creating Rule with IPv6..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        # Verify address6 'all' exists
        Send-Cmd "show firewall address6"
        
        Send-Cmd "config vpn ssl settings"
        Send-Cmd "config authentication-rule"
        Send-Cmd "edit 1"
        Send-Cmd "set groups SSL_VPN_Group"
        Send-Cmd "set portal full-access"
        
        Write-Host "--- Trying source-address6 ---"
        Send-Cmd "set source-address6 all"
        
        Send-Cmd "next"
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show vpn ssl settings"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Configuration attempt finished."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

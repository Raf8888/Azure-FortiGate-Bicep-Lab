Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Resetting User..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        # Reset User Password
        Send-Cmd "config user local"
        Send-Cmd "edit vpnuser"
        Send-Cmd "set type password"
        Send-Cmd "set passwd VpnUser123!"
        Send-Cmd "set status enable"
        Send-Cmd "next"
        Send-Cmd "end"

        # Verify Group
        Send-Cmd "config user group"
        Send-Cmd "edit SSL_VPN_Group"
        Send-Cmd "set member vpnuser"
        Send-Cmd "next"
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show user local vpnuser"
        Send-Cmd "show user group SSL_VPN_Group"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "User reset complete."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

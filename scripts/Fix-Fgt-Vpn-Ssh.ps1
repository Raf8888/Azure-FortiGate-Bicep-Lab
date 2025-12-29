Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    # AcceptKey is crucial to bypass host key verification prompt
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Applying configuration..."
        
        # Command block to add the rule
        # We join with `n (newline) to execute sequentially in one command context if possible, 
        # or use a ShellStream to be safe.
        # Let's use a ShellStream for interactive-like behavior which is safer for FortiGate config mode.
        
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        # Helper to write and read
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }

        # Read initial banner
        Start-Sleep -Seconds 2
        echo $Stream.Read()
        
        Send-Cmd "config vpn ssl settings"
        Send-Cmd "config authentication-rule"
        Send-Cmd "edit 1"
        Send-Cmd "set groups SSL_VPN_Group"
        Send-Cmd "set portal full-access"
        Send-Cmd "set source-address all"
        Send-Cmd "next"
        Send-Cmd "end"
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show vpn ssl settings"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Configuration applied and session closed."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

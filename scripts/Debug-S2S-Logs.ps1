Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122" # Site A
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to Site A ($FgtIp)..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Capturing IKE Debug Logs..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 100
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "diagnose debug application ike -1"
        Send-Cmd "diagnose debug enable"
        
        Write-Host "--- Triggering Negotiation ---"
        # Using diagnose vpn ike gateway flush to force re-negotiation
        Send-Cmd "diagnose vpn ike gateway flush name to_site_b"
        
        # Also ping to be sure
        Send-Cmd "execute ping 10.210.1.4"
        
        # Wait for logs
        Start-Sleep -Seconds 10
        echo $Stream.Read()
        
        Send-Cmd "diagnose debug disable"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
    }
}
catch {
    Write-Error "SSH Error: $_"
}

Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122" # Site A
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to Site A ($FgtIp)..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Checking Tunnel Status..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "get vpn ipsec tunnel summary"
        Send-Cmd "diagnose vpn tunnel list"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
    }
}
catch {
    Write-Error "SSH Error: $_"
}

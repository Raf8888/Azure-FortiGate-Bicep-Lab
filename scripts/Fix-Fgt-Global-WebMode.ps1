Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Enabling Global Web Mode..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "config system global"
        
        Write-Host "--- Checking Option ---"
        $Stream.WriteLine("set sslvpn-web-mode ?")
        Start-Sleep -Seconds 1
        echo $Stream.Read()
        
        Send-Cmd "set sslvpn-web-mode enable"
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show system global | grep sslvpn"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Global update attempt complete."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

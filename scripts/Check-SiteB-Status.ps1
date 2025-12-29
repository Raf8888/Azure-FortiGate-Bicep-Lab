Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "98.71.74.113"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to Site B ($FgtIp)..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Checking System Status..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "get system status"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
    }
}
catch {
    Write-Error "SSH Error: $_"
}

Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Adding Static Route..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "config router static"
        Send-Cmd "edit 2"
        Send-Cmd "set dst 10.201.0.0 255.255.0.0"
        Send-Cmd "set gateway 10.200.1.1"
        Send-Cmd "set device port2"
        Send-Cmd "next"
        Send-Cmd "end"
        
        Write-Host "Verifying Route..."
        Send-Cmd "get router info routing-table details 10.201.1.4"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Route added."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

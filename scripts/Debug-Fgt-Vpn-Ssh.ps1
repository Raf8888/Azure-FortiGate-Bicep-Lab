Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Debugging..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }

        Start-Sleep -Seconds 2
        echo $Stream.Read()
        
        Send-Cmd "config vpn ssl settings"
        Send-Cmd "config authentication-rule"
        Send-Cmd "edit 1"
        
        Write-Host "--- GET OUTPUT ---"
        Send-Cmd "get"
        
        Write-Host "--- ? OUTPUT ---"
        # Check valid commands
        $Stream.WriteLine("set source-address ?")
        Start-Sleep -Milliseconds 500
        echo $Stream.Read()
        
        Send-Cmd "end"
        Send-Cmd "end"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
    }
}
catch {
    Write-Error "SSH Error: $_"
}

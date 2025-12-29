Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Checking Portal Web Mode..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        Send-Cmd "config vpn ssl web portal"
        Send-Cmd "edit full-access"
        
        Write-Host "--- Checking web-mode options ---"
        $Stream.WriteLine("set web-mode ?")
        Start-Sleep -Seconds 1
        echo $Stream.Read()

        Write-Host "--- Enabling Web Mode / Landing Page ---"
        # Try both common variations
        Send-Cmd "set web-mode enable"
        Send-Cmd "set landing-page-mode enable"
        
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show vpn ssl web portal full-access"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Portal update attempt complete."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

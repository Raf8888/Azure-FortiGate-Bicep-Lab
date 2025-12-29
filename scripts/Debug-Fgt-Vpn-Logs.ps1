Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Enabling debug..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 200 -Rows 100
        
        # Function to ensure clean read
        function Clear-Stream { $null = $Stream.Read() }

        Start-Sleep -Seconds 1
        Clear-Stream
        
        $Stream.WriteLine("diagnose debug application sslvpn -1")
        $Stream.WriteLine("diagnose debug enable")
        
        Write-Host "Waiting 20 seconds for external traffic..."
        Start-Sleep -Seconds 20

        Write-Host "--- DEBUG LOGS ---"
        # Read the logs captured
        $Logs = $Stream.Read()
        if ($Logs) {
            # Filter for relevant error lines if possible, or print all
            Write-Host $Logs
        }
        else {
            Write-Host "No logs captured."
        }
        
        $Stream.WriteLine("diagnose debug disable")
        $Stream.WriteLine("diagnose debug reset")
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
    }
}
catch {
    Write-Error "SSH Error: $_"
}

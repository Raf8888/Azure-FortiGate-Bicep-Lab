Import-Module Posh-SSH -ErrorAction SilentlyContinue

$FgtIp = "108.142.251.122"
$Credential = New-Object System.Management.Automation.PSCredential ("fgtadmin", (ConvertTo-SecureString "LabNet!2025xY" -AsPlainText -Force))

try {
    Write-Host "Connecting to $FgtIp..."
    $Session = New-SSHSession -ComputerName $FgtIp -Credential $Credential -AcceptKey -Force

    if ($Session) {
        Write-Host "Connected. Configuring Split Tunneling..."
        $Stream = New-SSHShellStream -SessionId $Session.SessionId -TerminalName "vt100" -Columns 80 -Rows 24
        
        function Send-Cmd($cmd) {
            $Stream.WriteLine($cmd)
            Start-Sleep -Milliseconds 500
            echo $Stream.Read()
        }
        
        Start-Sleep -Seconds 1
        $Stream.Read()
        
        # 1. Create Address Objects for Lab Networks
        Send-Cmd "config firewall address"
        
        Send-Cmd "edit LAB_HUB"
        Send-Cmd "set subnet 10.200.0.0 255.255.0.0"
        Send-Cmd "next"
        
        Send-Cmd "edit LAB_SPOKE"
        Send-Cmd "set subnet 10.201.0.0 255.255.0.0"
        Send-Cmd "next"
        
        Send-Cmd "end"
        
        # 2. Enable Split Tunneling on Portal
        Send-Cmd "config vpn ssl web portal"
        Send-Cmd "edit full-access"
        Send-Cmd "set split-tunneling enable"
        Send-Cmd "set split-tunneling-routing-address LAB_HUB LAB_SPOKE"
        Send-Cmd "end"
        
        Write-Host "Verifying..."
        Send-Cmd "show vpn ssl web portal full-access"
        
        $Stream.Close()
        Remove-SSHSession -SessionId $Session.SessionId
        Write-Host "Split Tunneling configured."
    }
}
catch {
    Write-Error "SSH Error: $_"
}

$ErrorActionPreference = 'Stop'
Start-Transcript -Path 'C:\Windows\Temp\win11-stage1.log' -Append | Out-Null
Write-Output "[*] Win11 stage 1: network + domain join"

$adapters = @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Sort-Object ifIndex)
if (-not $adapters -or $adapters.Count -lt 1) { throw 'No up network adapters found' }
$nic1 = $null
foreach ($a in $adapters) {
    $cfg = Get-NetIPConfiguration -InterfaceIndex $a.ifIndex -ErrorAction SilentlyContinue
    if ($cfg -and $cfg.IPv4DefaultGateway) { $nic1 = $a; break }
}
if (-not $nic1) { $nic1 = $adapters[0] }
$nic2 = $adapters | Where-Object { $_.ifIndex -ne $nic1.ifIndex } | Select-Object -First 1

function Set-StaticIp($ifIndex, $ip, $prefix, $gateway) {
    Set-NetIPInterface -InterfaceIndex $ifIndex -Dhcp Disabled -ErrorAction SilentlyContinue | Out-Null
    Remove-NetIPAddress -InterfaceIndex $ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
    if ($gateway) {
        Remove-NetRoute -InterfaceIndex $ifIndex -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -Confirm:$false -ErrorAction SilentlyContinue
        New-NetIPAddress -InterfaceIndex $ifIndex -IPAddress $ip -PrefixLength $prefix -DefaultGateway $gateway -ErrorAction Stop | Out-Null
    } else {
        New-NetIPAddress -InterfaceIndex $ifIndex -IPAddress $ip -PrefixLength $prefix -ErrorAction Stop | Out-Null
    }
    Set-NetConnectionProfile -InterfaceIndex $ifIndex -NetworkCategory Private -ErrorAction SilentlyContinue
}

Set-StaticIp $nic1.ifIndex '10.0.2.5' 24 '10.0.2.1'
Set-DnsClientServerAddress -InterfaceIndex $nic1.ifIndex -ServerAddresses '10.0.2.4'
if ($nic2) { Set-StaticIp $nic2.ifIndex '10.10.0.5' 24 $null }

$ok = $false
for ($i = 0; $i -lt 30; $i++) {
    if (Test-NetConnection -ComputerName 10.0.2.4 -Port 389 -InformationLevel Quiet -WarningAction SilentlyContinue) { $ok = $true; break }
    Start-Sleep -Seconds 10
}
if (-not $ok) { throw 'DC LDAP 10.0.2.4:389 not reachable' }

$pw = ConvertTo-SecureString 'Password123!' -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential('LAB\Administrator', $pw)
Write-Output '[+] Joining lab.local ...'
Add-Computer -DomainName 'lab.local' -Credential $cred -OUPath 'OU=Workstations,DC=lab,DC=local' -Restart -Force
Stop-Transcript | Out-Null

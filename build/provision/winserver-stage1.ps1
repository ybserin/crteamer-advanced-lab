$ErrorActionPreference = 'Stop'
Start-Transcript -Path 'C:\Windows\Temp\winserver-stage1.log' -Append | Out-Null
Write-Output "[*] WinServer stage 1: network + AD DS promotion"

# Detected adapters: NIC1 = NAT1 (has a default gateway / DHCP lease), NIC2 = LAB-INT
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

Set-StaticIp $nic1.ifIndex '10.0.2.4' 24 '10.0.2.1'
Set-DnsClientServerAddress -InterfaceIndex $nic1.ifIndex -ServerAddresses '10.0.2.4'
if ($nic2) { Set-StaticIp $nic2.ifIndex '10.10.0.4' 24 $null }
Write-Output ("[+] NIC1={0} NIC2={1}" -f $nic1.Name, ($(if ($nic2) { $nic2.Name } else { 'none' })))

Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools -ErrorAction Stop | Out-Null
Write-Output "[+] AD-Domain-Services installed"

$dsrm = ConvertTo-SecureString 'Password123!' -AsPlainText -Force
Import-Module ADDSDeployment -ErrorAction Stop
try {
    Install-ADDSForest -DomainName 'lab.local' -DomainNetbiosName 'LAB' -InstallDns -SafeModeAdministratorPassword $dsrm -Force -ErrorAction Stop
} catch {
    Write-Output ("[!] Install-ADDSForest returned: " + $_.Exception.Message)
}
Stop-Transcript | Out-Null
# Promotion triggers a reboot automatically; host waits for DC guest readiness.

$ErrorActionPreference='Continue'
# Static IP on internal NIC (10.10.0.4). Find it by IP or by the non-default-route NIC.
$ifIp = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -eq '10.10.0.4' } | Select-Object -First 1
if (-not $ifIp) {
    $up = @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Sort-Object ifIndex)
    $defaultIf = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1).ifIndex
    $cand = $up | Where-Object { $_.ifIndex -ne $defaultIf } | Select-Object -First 1
    if (-not $cand) { $cand = $up | Select-Object -Last 1 }
    if ($cand) {
        Set-NetIPInterface -InterfaceIndex $cand.ifIndex -Dhcp Disabled -ErrorAction SilentlyContinue | Out-Null
        Remove-NetIPAddress -InterfaceIndex $cand.ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
        New-NetIPAddress -InterfaceIndex $cand.ifIndex -IPAddress '10.10.0.4' -PrefixLength 24 -ErrorAction SilentlyContinue | Out-Null
        $ifIp = Get-NetIPAddress -InterfaceIndex $cand.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -eq '10.10.0.4' } | Select-Object -First 1
    }
}
$if = if ($ifIp) { $ifIp.InterfaceAlias } else { 'Ethernet 2' }
if ($ifIp) { Set-NetConnectionProfile -InterfaceAlias $if -NetworkCategory Private -ErrorAction SilentlyContinue } else { Write-Output '[!] Internal NIC (10.10.0.4) not found' }

# Internal IIS site bound ONLY to 10.10.0.4:8080
$webRoot = 'C:\inetpub\internal'
New-Item -ItemType Directory -Force -Path $webRoot | Out-Null
Set-Content -Path (Join-Path $webRoot 'secret.txt') -Value 'FLAG{internal_segment_pivot_5f2d}' -Encoding ASCII
Set-Content -Path (Join-Path $webRoot 'index.html') -Value '<html><body><h1>Internal Management Portal</h1><p>Restricted to internal segment.</p></body></html>' -Encoding ASCII
& icacls.exe $webRoot /grant 'IIS_IUSRS:(OI)(CI)RX' /T /Q 2>&1 | Out-Null
Import-Module WebAdministration -ErrorAction SilentlyContinue
if (Test-Path 'IIS:\Sites\InternalMgmt') { Remove-Website -Name 'InternalMgmt' -ErrorAction SilentlyContinue }
New-Website -Name 'InternalMgmt' -Port 8080 -IPAddress '10.10.0.4' -PhysicalPath $webRoot -Force -ErrorAction SilentlyContinue | Out-Null
Start-Website -Name 'InternalMgmt' -ErrorAction SilentlyContinue
if (-not (Get-NetFirewallRule -DisplayName 'CRT-Internal-8080' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName 'CRT-Internal-8080' -Direction Inbound -Protocol TCP -LocalPort 8080 -RemoteAddress '10.10.0.0/24' -Action Allow -Profile Any | Out-Null
}

# Domain-admin flag on DC desktop (Admin/SYSTEM only)
$flagDir = 'C:\Users\Administrator\Desktop'
New-Item -ItemType Directory -Force -Path $flagDir | Out-Null
$flag = Join-Path $flagDir 'flag_da.txt'
Set-Content -Path $flag -Value 'FLAG{domain_admin_dcsync_3b9a}' -Encoding ASCII
& icacls.exe $flag /inheritance:r /grant '*S-1-5-18:F' '*S-1-5-32-544:F' /Q 2>&1 | Out-Null

Write-Output "=== WinServer internal net ==="
Get-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object InterfaceAlias,IPAddress,PrefixLength | Format-Table -AutoSize | Out-String | Write-Output
Get-Website -Name 'InternalMgmt' -ErrorAction SilentlyContinue | Select-Object Name,State,@{n='Binding';e={$_.Bindings.Collection.bindingInformation}} | Format-Table -AutoSize | Out-String | Write-Output
(Invoke-WebRequest -Uri 'http://10.10.0.4:8080/secret.txt' -UseBasicParsing -TimeoutSec 8 -ErrorAction SilentlyContinue).Content | Write-Output

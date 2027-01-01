$ErrorActionPreference='Continue'
# Internal NIC (LAB-INT) 10.10.0.5: find by IP or by the non-default-route NIC.
$ifIp = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -eq '10.10.0.5' } | Select-Object -First 1
if (-not $ifIp) {
    $up = @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Sort-Object ifIndex)
    $defaultIf = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1).ifIndex
    $cand = $up | Where-Object { $_.ifIndex -ne $defaultIf } | Select-Object -First 1
    if (-not $cand) { $cand = $up | Select-Object -Last 1 }
    if ($cand) {
        Set-NetIPInterface -InterfaceIndex $cand.ifIndex -Dhcp Disabled -ErrorAction SilentlyContinue | Out-Null
        Remove-NetIPAddress -InterfaceIndex $cand.ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
        New-NetIPAddress -InterfaceIndex $cand.ifIndex -IPAddress '10.10.0.5' -PrefixLength 24 -ErrorAction SilentlyContinue | Out-Null
        $ifIp = Get-NetIPAddress -InterfaceIndex $cand.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -eq '10.10.0.5' } | Select-Object -First 1
    }
}
$if = if ($ifIp) { $ifIp.InterfaceAlias } else { 'Ethernet 2' }
if ($ifIp) { Set-NetConnectionProfile -InterfaceAlias $if -NetworkCategory Private -ErrorAction SilentlyContinue } else { Write-Output '[!] Internal NIC (10.10.0.5) not found' }

# Flags
New-Item -ItemType Directory -Force -Path 'C:\Users\Public\Documents\flags' | Out-Null
Set-Content -Path 'C:\Users\Public\Documents\flags\flag1_foothold.txt' -Value 'FLAG{foothold_test_user_1a2b}' -Encoding ASCII
$sysflag = 'C:\Windows\System32\config\flag_system.txt'
Set-Content -Path $sysflag -Value 'FLAG{local_system_via_win11_privesc_7c4e}' -Encoding ASCII
& icacls.exe $sysflag /inheritance:r /grant '*S-1-5-18:F' '*S-1-5-32-544:F' /Q 2>&1 | Out-Null

# PowerShell logging / transcription policies
$psBase = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'
New-Item -Path "$psBase\ScriptBlockLogging" -Force | Out-Null
Set-ItemProperty -Path "$psBase\ScriptBlockLogging" -Name 'EnableScriptBlockLogging' -Value 1 -Type DWord
New-Item -Path "$psBase\Transcription" -Force | Out-Null
Set-ItemProperty -Path "$psBase\Transcription" -Name 'EnableTranscripting' -Value 1 -Type DWord
Set-ItemProperty -Path "$psBase\Transcription" -Name 'EnableInvocationHeader' -Value 1 -Type DWord
Set-ItemProperty -Path "$psBase\Transcription" -Name 'OutputDirectory' -Value 'C:\PSLogs' -Type String
New-Item -ItemType Directory -Force -Path 'C:\PSLogs' | Out-Null
& icacls.exe 'C:\PSLogs' /grant '*S-1-5-11:(OI)(CI)M' /Q 2>&1 | Out-Null

Write-Output "=== Win11 internal net ==="
Get-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object InterfaceAlias,IPAddress,PrefixLength | Format-Table -AutoSize | Out-String | Write-Output
try {
    $code = (Invoke-WebRequest -Uri 'http://10.10.0.4:8080/secret.txt' -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop).StatusCode
    Write-Output ("internal_http_status=" + $code)
} catch {
    Write-Output ("internal_http_error=" + $_.Exception.Message)
}

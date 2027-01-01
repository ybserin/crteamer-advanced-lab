Import-Module WebAdministration -ErrorAction SilentlyContinue
Write-Output "=== features ==="
Get-WindowsFeature Web-ASP,Web-Windows-Auth,Web-Basic-Auth,Web-Default-Doc,Web-Dir-Browsing,Web-Static-Content -ErrorAction SilentlyContinue | Select-Object Name,InstallState | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== app pool ==="
Get-WebAppPoolState -Name DefaultAppPool -ErrorAction SilentlyContinue | Format-List | Out-String | Write-Output
Write-Output "=== auth for CertSrv ==="
foreach ($p in 'anonymousAuthentication','windowsAuthentication') {
    $v = Get-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST/Default Web Site/CertSrv' -Filter "system.webServer/security/authentication/$p" -Name enabled -ErrorAction SilentlyContinue
    Write-Output ("$p=" + $v.Value)
}
Write-Output "=== default doc ==="
(Get-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST/Default Web Site/CertSrv' -Filter 'system.webServer/defaultDocument/files' -Name Collection -ErrorAction SilentlyContinue).Value | Out-String | Write-Output
Write-Output "=== physical path ==="
(Get-WebApplication -Site 'Default Web Site' -Name 'CertSrv' -ErrorAction SilentlyContinue).PhysicalPath
Write-Output "=== cipher/auth handlers ==="
& certutil.exe -v -urlfetch -verify 'C:\Windows\System32\CertSrv\en-US\certfnsh.asp' 2>&1 | Select-Object -First 2
Write-Output "=== IIS log tail ==="
$log = Get-ChildItem 'C:\inetpub\logs\LogFiles\W3SVC1' -Filter '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($log) { Get-Content $log.FullName -Tail 12 | Write-Output } else { Write-Output 'no iis log' }
Write-Output "=== dir acl ==="
& icacls.exe 'C:\Windows\System32\CertSrv\en-US' 2>&1 | Out-String | Write-Output

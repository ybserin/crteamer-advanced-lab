Import-Module WebAdministration -ErrorAction SilentlyContinue
$loc = 'Default Web Site/CertSrv'
try {
    Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/access' -Name sslFlags -Value 'None' -ErrorAction Stop
    Write-Output '[+] sslFlags set to None (via Location)'
} catch {
    Write-Output ("[!] set1: " + $_.Exception.Message)
    try {
        Set-WebConfigurationProperty -PSPath ("MACHINE/WEBROOT/APPHOST/" + $loc) -Filter 'system.webServer/security/access' -Name sslFlags -Value 'None' -ErrorAction Stop
        Write-Output '[+] sslFlags set to None (via PSPath)'
    } catch { Write-Output ("[!] set2: " + $_.Exception.Message) }
}
$v = Get-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/access' -Name sslFlags -ErrorAction SilentlyContinue
Write-Output ("sslFlags now = " + $v.Value)
# Also check for <access sslFlags> in web.config files and report
Get-Content 'C:\Windows\System32\CertSrv\en-US\web.config' -ErrorAction SilentlyContinue | Select-Object -First 25 | Out-String | Write-Output

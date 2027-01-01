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

# ESC8: Windows Authentication on, Anonymous off (expect 401 Negotiate/NTLM on /certsrv/)
try {
    Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/authentication/anonymousAuthentication' -Name enabled -Value 'False' -ErrorAction Stop
    Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/authentication/windowsAuthentication' -Name enabled -Value 'True' -ErrorAction Stop
    Write-Output '[+] CertSrv auth: Windows=True Anonymous=False'
} catch { Write-Output ("[!] auth config: " + $_.Exception.Message) }
try {
    $anon = (Get-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/authentication/anonymousAuthentication' -Name enabled).Value
    $win = (Get-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location $loc -Filter 'system.webServer/security/authentication/windowsAuthentication' -Name enabled).Value
    Write-Output ("[i] CertSrv auth now: Windows={0} Anonymous={1}" -f $win, $anon)
} catch { Write-Output ("[!] auth read: " + $_.Exception.Message) }

# Also check for <access sslFlags> in web.config files and report
Get-Content 'C:\Windows\System32\CertSrv\en-US\web.config' -ErrorAction SilentlyContinue | Select-Object -First 25 | Out-String | Write-Output

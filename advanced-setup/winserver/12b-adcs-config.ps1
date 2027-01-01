$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\crteamer-adv-adcs2.log'
Remove-Item $log -Force -ErrorAction SilentlyContinue
Start-Transcript -Path $log | Out-Null
Import-Module ServerManager -ErrorAction SilentlyContinue

Write-Output "[*] Web Enrollment feature"
try {
    $r = Install-WindowsFeature -Name ADCS-Web-Enrollment -IncludeManagementTools -ErrorAction Stop
    Write-Output ("[+] ADCS-Web-Enrollment Success={0} RestartNeeded={1}" -f $r.Success, $r.RestartNeeded)
} catch { Write-Output ("[!] WebEnrollment feature: " + $_.Exception.Message) }

Write-Output "[*] Install CA"
try {
    $res = Install-AdcsCertificationAuthority -CAType EnterpriseRootCA -CACommonName 'LAB-CA' `
        -CryptoProviderName 'RSA#Microsoft Software Key Storage Provider' -KeyLength 2048 `
        -HashAlgorithmName SHA256 -ValidityPeriod Years -ValidityPeriodUnits 5 -Force -ErrorAction Stop
    Write-Output ("[+] CA status: " + $res.Status)
} catch { Write-Output ("[!] CA error: " + $_.Exception.Message) }

Write-Output "[*] Install Web Enrollment service"
try {
    $we = Install-AdcsWebEnrollment -Force -ErrorAction Stop
    Write-Output ("[+] WebEnrollment status: " + $we.Status)
} catch { Write-Output ("[!] WebEnrollment service error: " + $_.Exception.Message) }

Write-Output "[*] Configure User template for ESC1"
try {
    $tplDN = 'CN=User,CN=Certificate Templates,CN=Public Key Services,CN=Services,CN=Configuration,DC=lab,DC=local'
    $tpl = Get-ADObject -Identity $tplDN -Properties 'msPKI-Certificate-Name-Flag','msPKI-Enrollment-Flag','pKIExtendedKeyUsage','flags' -ErrorAction Stop
    Write-Output ("[i] Before: NameFlag={0} EnrollFlag={1} EKU={2} flags={3}" -f $tpl.'msPKI-Certificate-Name-Flag', $tpl.'msPKI-Enrollment-Flag', ($tpl.pKIExtendedKeyUsage -join ','), $tpl.flags)
    Set-ADObject -Identity $tplDN -Replace @{'msPKI-Certificate-Name-Flag'=1} -ErrorAction Stop
    $tpl2 = Get-ADObject -Identity $tplDN -Properties 'msPKI-Certificate-Name-Flag','msPKI-Enrollment-Flag'
    Write-Output ("[+] After: NameFlag={0} EnrollFlag={1}" -f $tpl2.'msPKI-Certificate-Name-Flag', $tpl2.'msPKI-Enrollment-Flag')
    & certutil.exe -SetCATemplates +User 2>&1 | Select-Object -Last 4 | ForEach-Object { Write-Output ("CERTUTIL: " + $_) }
} catch { Write-Output ("[!] Template error: " + $_.Exception.Message) }

Write-Output "[*] Services"
Get-Service CertSvc,W3SVC -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "===ADCS_CONFIG_DONE==="
Stop-Transcript | Out-Null

$ErrorActionPreference = 'Continue'
try { Start-Transcript -Path 'C:\Windows\Temp\crteamer-adv-adcs.log' -Append | Out-Null } catch {}
Import-Module ServerManager -ErrorAction SilentlyContinue

Write-Output "[*] Installing ADCS features"
foreach ($f in 'AD-Certificate','ADCS-Web-Enrollment') {
    try {
        $r = Install-WindowsFeature -Name $f -IncludeManagementTools -ErrorAction Stop
        Write-Output ("[+] Feature {0} Success={1} RestartNeeded={2}" -f $f,$r.Success,$r.RestartNeeded)
    } catch { Write-Output ("[!] Feature {0}: {1}" -f $f,$_.Exception.Message) }
}
Get-Command Install-AdcsCertificationAuthority,Install-AdcsWebEnrollment -ErrorAction SilentlyContinue |
    Select-Object Name,Source | Format-Table -AutoSize | Out-String | Write-Output

# Install Enterprise Root CA if not already present
$caSvc = Get-Service CertSvc -ErrorAction SilentlyContinue
if (-not $caSvc) {
    try {
        $res = Install-AdcsCertificationAuthority -CAType EnterpriseRootCA -CACommonName 'LAB-CA' `
            -CryptoProviderName 'RSA#Microsoft Software Key Storage Provider' -KeyLength 2048 `
            -HashAlgorithmName SHA256 -ValidityPeriod Years -ValidityPeriodUnits 5 -Force -ErrorAction Stop
        Write-Output ("[+] CA install status: " + $res.Status)
    } catch { Write-Output ("[!] CA install error: " + $_.Exception.Message) }
} else { Write-Output "[=] CertSvc already exists" }

# Web Enrollment
try {
    $we = Install-AdcsWebEnrollment -Force -ErrorAction Stop
    Write-Output ("[+] WebEnrollment install status: " + $we.Status)
} catch { Write-Output ("[!] WebEnrollment error: " + $_.Exception.Message) }

Get-Service CertSvc,W3SVC -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String | Write-Output

# Configure default User template for ESC1 if CA is installed
try {
    $tplDN = 'CN=User,CN=Certificate Templates,CN=Public Key Services,CN=Services,CN=Configuration,DC=lab,DC=local'
    $tpl = Get-ADObject -Identity $tplDN -Properties 'msPKI-Certificate-Name-Flag','msPKI-Enrollment-Flag','pKIExtendedKeyUsage','flags' -ErrorAction Stop
    Write-Output ("[i] Before: NameFlag={0} EnrollFlag={1} EKU={2} flags={3}" -f $tpl.'msPKI-Certificate-Name-Flag', $tpl.'msPKI-Enrollment-Flag', ($tpl.pKIExtendedKeyUsage -join ','), $tpl.flags)
    Set-ADObject -Identity $tplDN -Replace @{'msPKI-Certificate-Name-Flag'=1} -ErrorAction Stop
    Write-Output "[+] User template msPKI-Certificate-Name-Flag=1 (Enrollee Supplies Subject)"
    $tpl2 = Get-ADObject -Identity $tplDN -Properties 'msPKI-Certificate-Name-Flag','msPKI-Enrollment-Flag','pKIExtendedKeyUsage','flags'
    Write-Output ("[i] After: NameFlag={0} EnrollFlag={1} EKU={2}" -f $tpl2.'msPKI-Certificate-Name-Flag', $tpl2.'msPKI-Enrollment-Flag', ($tpl2.pKIExtendedKeyUsage -join ','))
} catch { Write-Output ("[!] Template ESC1 config error: " + $_.Exception.Message) }

# Publish User template if certutil available
try { & certutil.exe -SetCATemplates +User 2>&1 | Select-Object -Last 3 | Out-String | Write-Output } catch {}
Write-Output "===ADCS_INSTALL_DONE==="
try { Stop-Transcript | Out-Null } catch {}

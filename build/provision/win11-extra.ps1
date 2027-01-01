$ErrorActionPreference = 'Continue'
Start-Transcript -Path 'C:\Windows\Temp\win11-extra.log' -Append | Out-Null
$weakSDDL = 'D:(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;AU)S:(AU;FA;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;WD)'

# VulnSvc (was present in the original manual lab; recreate for build)
New-Item -ItemType Directory -Force -Path 'C:\ProgramData\VulnSvc' | Out-Null
Copy-Item 'C:\Windows\System32\cmd.exe' 'C:\ProgramData\VulnSvc\svc.exe' -Force
& icacls.exe 'C:\ProgramData\VulnSvc' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
$svc = Get-Service VulnSvc -ErrorAction SilentlyContinue
if (-not $svc) {
    & sc.exe create VulnSvc binPath= 'C:\ProgramData\VulnSvc\svc.exe' start= demand obj= 'LocalSystem' 2>&1 | Out-Null
}
& sc.exe config VulnSvc start= demand 2>&1 | Out-Null
& sc.exe sdset VulnSvc $weakSDDL 2>&1 | Out-Null
& sc.exe config VulnUnquoted start= demand 2>&1 | Out-Null
& sc.exe config WinRM start= auto 2>&1 | Out-Null
& sc.exe config VulnImpSvc start= demand 2>&1 | Out-Null
& sc.exe config WeakConfigSvc start= demand 2>&1 | Out-Null
Write-Output '[+] VulnSvc + service start/sddl config applied'
Write-Output '===WIN11_EXTRA_DONE==='
Stop-Transcript | Out-Null

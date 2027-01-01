$ErrorActionPreference='Continue'
$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -WindowStyle Hidden -Command "Start-Service WinRM -ErrorAction SilentlyContinue"'
$trg = New-ScheduledTaskTrigger -AtStartup
$prn = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName 'CRT-StartWinRM' -Action $act -Trigger $trg -Principal $prn -Settings $set -Force | Out-Null
Write-Output "TASK_REGISTERED"
Get-Service WinRM,TermService,Spooler -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String | Write-Output
Get-ScheduledTask -TaskName 'VulnBackupTask','VulnDllTask','CRT-StartWinRM' -ErrorAction SilentlyContinue | Select-Object TaskName,State | Format-Table -AutoSize | Out-String | Write-Output
$srp = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers' -ErrorAction SilentlyContinue
Write-Output ("SRP DefaultLevel=" + $srp.DefaultLevel + " PolicyScope=" + $srp.PolicyScope)
Get-NetTCPConnection -LocalPort 5985,3389 -State Listen -ErrorAction SilentlyContinue | Select-Object LocalPort | Sort-Object LocalPort -Unique | Format-Table -AutoSize | Out-String | Write-Output

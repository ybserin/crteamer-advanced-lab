$ErrorActionPreference='Continue'
$cmd = 'Start-Sleep -Seconds 20; for($i=0;$i -lt 6;$i++){ try { Start-Service WinRM -ErrorAction Stop; break } catch { Start-Sleep -Seconds 10 } }'
$arg = '-NoProfile -WindowStyle Hidden -Command "' + $cmd + '"'
$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
$trg = New-ScheduledTaskTrigger -AtStartup
$prn = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName 'CRT-StartWinRM' -Action $act -Trigger $trg -Principal $prn -Settings $set -Force | Out-Null
& sc.exe failure WinRM reset= 86400 actions= restart/10000/restart/10000/restart/10000 2>&1 | Out-Null
Write-Output "TASK_UPDATED"
# Test: stop WinRM, run task, wait for delayed loop
Stop-Service WinRM -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Start-ScheduledTask -TaskName 'CRT-StartWinRM'
Start-Sleep -Seconds 35
Get-Service WinRM | Select-Object Status,StartType | Format-List | Out-String | Write-Output
Get-ScheduledTaskInfo -TaskName 'CRT-StartWinRM' | Select-Object LastRunTime,LastTaskResult | Format-List | Out-String | Write-Output
Get-NetTCPConnection -LocalPort 5985 -State Listen -ErrorAction SilentlyContinue | Select-Object LocalPort,State | Format-Table -AutoSize | Out-String | Write-Output

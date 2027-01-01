$ErrorActionPreference='Continue'
Get-Service WinRM -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-List | Out-String | Write-Output
$t = Get-ScheduledTaskInfo -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue
$t | Select-Object LastRunTime,LastTaskResult,NextRunTime | Format-List | Out-String | Write-Output
Get-ScheduledTask -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue | Select-Object TaskName,State | Format-Table -AutoSize | Out-String | Write-Output
Get-NetFirewallRule -DisplayName 'CRT-WinRM-HTTP' -ErrorAction SilentlyContinue | Select-Object DisplayName,Enabled,Action,Profile | Format-Table -AutoSize | Out-String | Write-Output
Get-NetTCPConnection -LocalPort 5985 -State Listen -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String | Write-Output
try { Start-Service WinRM -ErrorAction Stop; Write-Output 'STARTED' } catch { Write-Output ("START_ERR: " + $_.Exception.Message) }
Start-Sleep -Seconds 2
Get-Service WinRM | Select-Object Status,StartType | Format-List | Out-String | Write-Output
Get-NetTCPConnection -LocalPort 5985 -State Listen -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String | Write-Output

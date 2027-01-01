$ErrorActionPreference='Continue'
Stop-ScheduledTask -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue
Disable-ScheduledTask -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue | Out-Null
& sc.exe config WinRM start= delayed-auto 2>&1 | Out-String | Write-Output
& sc.exe qc WinRM 2>&1 | Select-String 'START_TYPE' | Out-String | Write-Output
& shutdown.exe /r /t 0 /f

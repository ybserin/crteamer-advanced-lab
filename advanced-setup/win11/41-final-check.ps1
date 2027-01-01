$ErrorActionPreference='Continue'
Get-Service WinRM,TermService -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String | Write-Output
Get-ScheduledTask -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue | Select-Object TaskName,State | Format-Table -AutoSize | Out-String | Write-Output
Get-ScheduledTaskInfo -TaskName 'CRT-StartWinRM' -ErrorAction SilentlyContinue | Select-Object LastRunTime,LastTaskResult | Format-List | Out-String | Write-Output
Get-NetIPAddress -InterfaceAlias 'Ethernet 2' -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object IPAddress,PrefixLength | Format-Table -AutoSize | Out-String | Write-Output
try { $r = Invoke-WebRequest -Uri 'http://10.10.0.4:8080/secret.txt' -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop; Write-Output ("INTERNAL_FLAG=" + $r.Content) } catch { Write-Output ("INTERNAL_ERR=" + $_.Exception.Message) }
Write-Output ("flag1=" + (Test-Path 'C:\Users\Public\Documents\flags\flag1_foothold.txt'))
Write-Output ("sysflag=" + (Test-Path 'C:\Windows\System32\config\flag_system.txt'))

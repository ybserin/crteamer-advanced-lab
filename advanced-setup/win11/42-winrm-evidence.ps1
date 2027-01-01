$ErrorActionPreference='Continue'
Write-Output "=== sc qc WinRM ==="
& sc.exe qc WinRM 2>&1 | Out-String | Write-Output
Write-Output "=== PowerShell processes ==="
Get-Process powershell -ErrorAction SilentlyContinue | Select-Object Id,CPU,StartTime | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== System events mentioning WinRM ==="
Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddMinutes(-20)} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'WinRM|Windows Remote Management' } | Select-Object -First 8 TimeCreated,Id,LevelDisplayName,Message | Format-List | Out-String | Write-Output
Write-Output "=== WinRM operational ==="
Get-WinEvent -LogName 'Microsoft-Windows-WinRM/Operational' -MaxEvents 10 -ErrorAction SilentlyContinue | Select-Object TimeCreated,Id,LevelDisplayName,Message | Format-List | Out-String | Write-Output
Write-Output "=== manual start test ==="
try { Start-Service WinRM -ErrorAction Stop; Write-Output 'STARTED' } catch { Write-Output ("START_ERR: " + $_.Exception.Message) }
Start-Sleep -Seconds 2
Get-Service WinRM | Select-Object Status,StartType | Format-List | Out-String | Write-Output

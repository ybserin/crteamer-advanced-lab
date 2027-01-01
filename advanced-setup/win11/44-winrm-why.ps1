$ErrorActionPreference='Continue'
& sc.exe queryex WinRM 2>&1 | Out-String | Write-Output
Write-Output "=== SCM events ==="
Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddMinutes(-15)} -ErrorAction SilentlyContinue |
  Where-Object { $_.ProviderName -eq 'Service Control Manager' -and ($_.Message -match 'WinRM' -or $_.Id -in 7000,7009,7023,7031,7034) } |
  Select-Object -First 10 TimeCreated,Id,LevelDisplayName,Message | Format-List | Out-String | Write-Output
Write-Output "=== WinRM operational recent ==="
Get-WinEvent -LogName 'Microsoft-Windows-WinRM/Operational' -MaxEvents 6 -ErrorAction SilentlyContinue | Select-Object TimeCreated,Id,LevelDisplayName,Message | Format-List | Out-String | Write-Output
Write-Output "=== start type raw ==="
(Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\WinRM' -ErrorAction SilentlyContinue).Start
Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\WinRM' -Name DelayedAutoStart -ErrorAction SilentlyContinue | Select-Object DelayedAutoStart | Format-List | Out-String | Write-Output

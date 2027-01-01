$ErrorActionPreference='Continue'
Write-Output ("before: " + ((Get-Service WinRM | Select-Object Status,StartType | Out-String).Trim()))
Enable-PSRemoting -SkipNetworkProfileCheck -Force -ErrorAction SilentlyContinue | Out-Null
Set-Service WinRM -StartupType Automatic
Start-Service WinRM -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Write-Output ("after: " + ((Get-Service WinRM | Select-Object Status,StartType | Out-String).Trim()))
Get-NetFirewallRule -DisplayName 'CRT-WinRM-HTTP' -ErrorAction SilentlyContinue | Select-Object DisplayName,Enabled,Action | Format-Table -AutoSize | Out-String | Write-Output
Get-NetTCPConnection -LocalPort 5985 -State Listen -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort | Format-Table -AutoSize | Out-String | Write-Output

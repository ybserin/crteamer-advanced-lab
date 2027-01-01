$ErrorActionPreference='Continue'
& sc.exe config VulnSvc start= demand 2>&1 | Out-String | Write-Output
& sc.exe config VulnUnquoted start= demand 2>&1 | Out-String | Write-Output
& sc.exe config WinRM start= auto 2>&1 | Out-String | Write-Output
& sc.exe qc WinRM 2>&1 | Select-String 'START_TYPE' | Out-String | Write-Output
& shutdown.exe /r /t 0 /f

$ErrorActionPreference='Continue'
$sddl = 'D:(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;AU)S:(AU;FA;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;WD)'
& sc.exe sdset VulnSvc $sddl 2>&1 | Out-String | Write-Output
& sc.exe sdshow VulnSvc 2>&1 | Out-String | Write-Output
& sc.exe qc VulnSvc 2>&1 | Select-String 'START_TYPE|BINARY_PATH_NAME' | Out-String | Write-Output

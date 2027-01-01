$ErrorActionPreference = 'Continue'
Write-Output "=== services ==="
Get-Service VulnSvc,VulnImpSvc,WeakConfigSvc,VulnUnquoted,WinRM,TermService -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== tasks ==="
Get-ScheduledTask -TaskName VulnBackupTask,VulnDllTask -ErrorAction SilentlyContinue | Select-Object TaskName,State | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== app.dll task files ==="
Test-Path 'C:\Program Files\VulnDll\app.exe'; Test-Path 'C:\ProgramData\VulnDll'
Write-Output "=== pivot reachability Win11 -> DC WinRM ==="
$r = Test-NetConnection -ComputerName 10.0.2.4 -Port 5985 -InformationLevel Quiet -WarningAction SilentlyContinue
Write-Output ("DC_5985_from_Win11=" + $r)
$pw = ConvertTo-SecureString 'Password123!' -AsPlainText -Force
$credA = New-Object System.Management.Automation.PSCredential('LAB\Administrator',$pw)
try {
    $out = Invoke-Command -ComputerName WIN-AHEKOF54CB1.lab.local -Credential $credA -ScriptBlock { hostname; whoami } -ErrorAction Stop
    Write-Output ("WINRM_OK: " + ($out -join ' | '))
} catch { Write-Output ("WINRM_ERR: " + $_.Exception.Message) }
Write-Output "=== JEA as LAB\\test.user ==="
$credU = New-Object System.Management.Automation.PSCredential('LAB\test.user',$pw)
try {
    $s = New-PSSession -ComputerName WIN-AHEKOF54CB1.lab.local -ConfigurationName 'JEA-Helpdesk' -Credential $credU -ErrorAction Stop
    $r1 = Invoke-Command -Session $s -ScriptBlock { Get-ADUser -Filter * | Select-Object -First 3 SamAccountName } -ErrorAction Stop
    Write-Output ("JEA_OK: " + (($r1 | ForEach-Object { $_.SamAccountName }) -join ','))
    Remove-PSSession $s
} catch { Write-Output ("JEA_ERR: " + $_.Exception.Message) }
Write-Output "=== Win11 WinRM from localhost quick ==="
Get-NetTCPConnection -LocalPort 5985,3389 -State Listen -ErrorAction SilentlyContinue | Select-Object LocalPort,State | Format-Table -AutoSize | Out-String | Write-Output

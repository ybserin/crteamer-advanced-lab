$ErrorActionPreference='Continue'
$pw = ConvertTo-SecureString 'Password123!' -AsPlainText -Force
$credU = New-Object System.Management.Automation.PSCredential('LAB\test.user',$pw)
try {
  $s = New-PSSession -ComputerName WIN-AHEKOF54CB1.lab.local -ConfigurationName 'JEA-Helpdesk' -Credential $credU -ErrorAction Stop
  Write-Output "JEA_SESSION_OPEN=True"
  try { $o = Invoke-Command -Session $s -ScriptBlock { Get-ADUser -Identity test.user | Format-List Name,SamAccountName,Enabled } -ErrorAction Stop; Write-Output ("ALLOWED: " + ($o -join ' ')) } catch { Write-Output ("ALLOWED_ERR: " + $_.Exception.Message) }
  try { $o2 = Invoke-Command -Session $s -ScriptBlock { Get-Service WinRM | Format-List Name,Status } -ErrorAction Stop; Write-Output ("ALLOWED2: " + ($o2 -join ' ')) } catch { Write-Output ("ALLOWED2_ERR: " + $_.Exception.Message) }
  try { Invoke-Command -Session $s -ScriptBlock { Remove-ADUser -Identity test.user -Confirm:$false } -ErrorAction Stop | Out-Null; Write-Output "BLOCK_FAIL: Remove-ADUser executed" } catch { Write-Output "BLOCKED_OK: Remove-ADUser denied" }
  Remove-PSSession $s
} catch { Write-Output ("JEA_SESSION_ERR: " + $_.Exception.Message) }

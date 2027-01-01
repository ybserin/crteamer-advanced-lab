$ErrorActionPreference='Stop'
Import-Module GroupPolicy -ErrorAction Stop
$backupRoot = 'C:\Windows\Temp\srp-gpo-backup'
if (Test-Path $backupRoot) { Remove-Item $backupRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
$g = Backup-GPO -Name 'SRP-Workstations' -Path $backupRoot -Comment 'CRTeamer build SRP backup'
Write-Output ("BackupId=" + $g.Id + " Name=" + $g.DisplayName)
$zip = 'C:\Windows\Temp\srp-gpo.zip'
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $backupRoot '*') -DestinationPath $zip -Force
Write-Output ("ZIP=" + (Get-Item $zip).Length)

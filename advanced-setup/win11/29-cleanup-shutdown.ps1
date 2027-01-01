Get-Process sliver_test -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Program Files\VulnDll\sliver_test.exe' -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\Temp\crteamer-dl' -Recurse -Force -ErrorAction SilentlyContinue
Write-Output "CLEANED"
& shutdown.exe /s /t 0 /f

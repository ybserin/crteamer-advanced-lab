$ErrorActionPreference = 'Stop'
$zip = 'C:\Windows\Temp\crteamer-bundle.zip'
$dst = 'C:\Windows\Temp\crteamer'
if (Test-Path $dst) { Remove-Item $dst -Recurse -Force -ErrorAction SilentlyContinue }
Expand-Archive -Path $zip -DestinationPath $dst -Force
Get-ChildItem $dst | Select-Object -ExpandProperty Name

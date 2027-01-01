Import-Module WebAdministration -ErrorAction SilentlyContinue
Write-Output "=== IIS sites ==="
Get-Website | Select-Object Name,State,@{n='Bindings';e={$_.Bindings.Collection.bindingInformation}} | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== IIS applications ==="
Get-WebApplication -Site 'Default Web Site' -ErrorAction SilentlyContinue | Select-Object Path,PhysicalPath,ApplicationPool | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== certsrv dir ==="
Test-Path 'C:\Windows\System32\CertSrv\CertEnroll'
Get-ChildItem 'C:\Windows\System32\CertSrv' -ErrorAction SilentlyContinue | Select-Object -First 5 Name | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== retry Install-AdcsWebEnrollment ==="
try {
    $r = Install-AdcsWebEnrollment -Force -ErrorAction Stop
    Write-Output ("OK object: " + ($r | Format-List * | Out-String))
} catch { Write-Output ("ERR: " + $_.Exception.Message) }
Write-Output "=== localhost certsrv ==="
try { $w = Invoke-WebRequest -Uri 'http://localhost/certsrv/' -UseBasicParsing -MaximumRedirection 2 -ErrorAction Stop; Write-Output ("HTTP " + $w.StatusCode) } catch { Write-Output ("LOCAL_WEB_ERR: " + $_.Exception.Message) }
Write-Output "=== certutil CA info ==="
& certutil.exe -CAInfo 2>&1 | Select-Object -First 15 | Out-String | Write-Output

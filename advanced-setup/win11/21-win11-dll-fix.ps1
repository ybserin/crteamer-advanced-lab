$ErrorActionPreference = 'Continue'
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) { $csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
Write-Output ("csc=" + $csc + " exists=" + (Test-Path $csc))
$code = @'
using System;
using System.Runtime.InteropServices;
public class Program {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr LoadLibrary(string lpFileName);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool FreeLibrary(IntPtr hModule);
    public static void Main() {
        IntPtr h = LoadLibrary("helper.dll");
        System.Threading.Thread.Sleep(300);
        if (h != IntPtr.Zero) { FreeLibrary(h); }
    }
}
'@
$codePath = 'C:\Program Files\VulnDll\app.cs'
Set-Content -Path $codePath -Value $code -Encoding ASCII
if (Test-Path $csc) {
    $out = & $csc /nologo /target:exe /out:'C:\Program Files\VulnDll\app.exe' $codePath 2>&1
    Write-Output ("csc_rc=" + $LASTEXITCODE)
    $out | Select-Object -First 12 | ForEach-Object { Write-Output ("CSC: " + $_) }
    Remove-Item $codePath -Force -ErrorAction SilentlyContinue
} else {
    Write-Output "csc not found anywhere expected"
}
$app = 'C:\Program Files\VulnDll\app.exe'
Write-Output ("app_exists=" + (Test-Path $app))
if (Test-Path $app) {
    $prn = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    $act = New-ScheduledTaskAction -Execute $app -WorkingDirectory 'C:\ProgramData\VulnDll'
    $trg = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 5)
    $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
    Register-ScheduledTask -TaskName 'VulnDllTask' -Action $act -Trigger $trg -Principal $prn -Settings $set -Force | Out-Null
    & icacls.exe 'C:\ProgramData\VulnDll' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
    Write-Output "[+] VulnDllTask registered"
}

# Validate VulnBackupTask (SYSTEM scheduled task)
try {
    Start-ScheduledTask -TaskName 'VulnBackupTask' -ErrorAction Stop
    Start-Sleep -Seconds 5
    $marker = 'C:\ProgramData\VulnTask\marker.txt'
    Write-Output ("vulntask_marker=" + (Test-Path $marker))
    if (Test-Path $marker) { Get-Content $marker -Tail 2 | ForEach-Object { Write-Output ("MARKER: " + $_) } }
    Get-ScheduledTaskInfo -TaskName 'VulnBackupTask' | Select-Object LastRunTime,LastTaskResult,NextRunTime | Format-List | Out-String | Write-Output
} catch { Write-Output ("[!] VulnBackupTask test: " + $_.Exception.Message) }

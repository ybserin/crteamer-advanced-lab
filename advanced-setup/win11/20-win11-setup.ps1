$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\crteamer-adv-win11.log'
try { Start-Transcript -Path $log -Append | Out-Null } catch {}

Write-Output "[i] whoami=$(& whoami)"

# --- 1. Local accounts / groups ---
& net.exe user vboxuser "Vboxuser2026!" 2>&1 | Out-Null
Write-Output "[+] Local vboxuser password reset to Vboxuser2026!"
& net.exe localgroup "Remote Desktop Users" "LAB\test.user" /add 2>&1 | Out-Null
Write-Output "[+] LAB\test.user added to Remote Desktop Users"

# --- 2. WinRM + RDP ---
Enable-PSRemoting -SkipNetworkProfileCheck -Force -ErrorAction SilentlyContinue | Out-Null
Set-Service WinRM -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service WinRM -ErrorAction SilentlyContinue
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 0 -Force
Set-Service TermService -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service TermService -ErrorAction SilentlyContinue
Write-Output "[+] WinRM and RDP enabled"

# --- 3. Firewall rules from lab network ---
$rules = @(
    @{Name='CRT-WinRM-HTTP'; Port='5985'},
    @{Name='CRT-RDP'; Port='3389'},
    @{Name='CRT-SMB'; Port='445'},
    @{Name='CRT-RPC-Endpoint'; Port='135'},
    @{Name='CRT-RPC-Dynamic'; Port='49152-65535'}
)
foreach ($r in $rules) {
    if (-not (Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -DisplayName $r.Name -Direction Inbound -Action Allow -Protocol TCP -LocalPort $r.Port -RemoteAddress '10.0.2.0/24' -Profile Any | Out-Null
    }
}
if (-not (Get-NetFirewallRule -DisplayName 'CRT-ICMPv4' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName 'CRT-ICMPv4' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow -RemoteAddress '10.0.2.0/24' -Profile Any | Out-Null
}
Write-Output "[+] Firewall allow rules added for 10.0.2.0/24"

# --- 4. Cached logons / SMB signing ---
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name CachedLogonsCount -Value '10' -Force
Set-SmbServerConfiguration -RequireSecuritySignature $false -EnableSecuritySignature $true -Force -ErrorAction SilentlyContinue
Set-SmbClientConfiguration -RequireSecuritySignature $false -EnableSecuritySignature $true -Force -ErrorAction SilentlyContinue
Write-Output "[+] CachedLogonsCount=10; SMB signing not required"

# --- 5. VulnSvc ACL refresh + new weak service surfaces ---
New-Item -ItemType Directory -Force -Path 'C:\ProgramData\VulnSvc','C:\ProgramData\VulnImpSvc','C:\ProgramData\WeakSvc','C:\VulnApp','C:\ProgramData\VulnTask','C:\ProgramData\VulnDll','C:\Program Files\VulnDll','C:\Temp' | Out-Null
& icacls.exe 'C:\ProgramData\VulnSvc' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
& icacls.exe 'C:\Temp' /grant '*S-1-5-11:(OI)(CI)M' /Q 2>&1 | Out-Null

$weakSDDL = 'D:(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;AU)S:(AU;FA;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;WD)'

# 5a. LocalService impersonation vector
if (Get-Service VulnImpSvc -ErrorAction SilentlyContinue) { & sc.exe delete VulnImpSvc 2>&1 | Out-Null; Start-Sleep -Milliseconds 800 }
Copy-Item 'C:\Windows\System32\cmd.exe' 'C:\ProgramData\VulnImpSvc\svc.exe' -Force
& icacls.exe 'C:\ProgramData\VulnImpSvc' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
& sc.exe create VulnImpSvc binPath= 'C:\ProgramData\VulnImpSvc\svc.exe' start= demand obj= 'NT AUTHORITY\LocalService' 2>&1 | Out-Null
& sc.exe sdset VulnImpSvc $weakSDDL 2>&1 | Out-Null
Write-Output "[+] VulnImpSvc created (LocalService, test.user-writable binary, startable by Authenticated Users)"

# 5b. Weak service configuration ACL
if (Get-Service WeakConfigSvc -ErrorAction SilentlyContinue) { & sc.exe delete WeakConfigSvc 2>&1 | Out-Null; Start-Sleep -Milliseconds 800 }
Copy-Item 'C:\Windows\System32\cmd.exe' 'C:\ProgramData\WeakSvc\svc.exe' -Force
& sc.exe create WeakConfigSvc binPath= 'C:\ProgramData\WeakSvc\svc.exe' start= demand obj= 'LocalSystem' 2>&1 | Out-Null
& sc.exe sdset WeakConfigSvc $weakSDDL 2>&1 | Out-Null
Write-Output "[+] WeakConfigSvc created (LocalSystem; Authenticated Users can change config/start)"

# 5c. Unquoted service path
if (Get-Service VulnUnquoted -ErrorAction SilentlyContinue) { & sc.exe delete VulnUnquoted 2>&1 | Out-Null; Start-Sleep -Milliseconds 800 }
Copy-Item 'C:\Windows\System32\cmd.exe' 'C:\VulnApp\legit svc.exe' -Force
& icacls.exe 'C:\VulnApp' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
& sc.exe create VulnUnquoted binPath= 'C:\VulnApp\legit svc.exe' start= auto obj= 'LocalSystem' 2>&1 | Out-Null
& sc.exe sdset VulnUnquoted $weakSDDL 2>&1 | Out-Null
$qc = & sc.exe qc VulnUnquoted 2>&1 | Out-String
Write-Output ("[+] VulnUnquoted created; ImagePath line: " + (($qc -split "`n" | Where-Object {$_ -match 'BINARY_PATH_NAME'}) -join ' ').Trim())

# --- 6. SYSTEM scheduled task with writable PowerShell script ---
$taskDir = 'C:\ProgramData\VulnTask'
Set-Content -Path "$taskDir\run.ps1" -Value '$stamp = Get-Date -Format o; Add-Content -Path "C:\ProgramData\VulnTask\marker.txt" -Value "SYSTEM task ran $stamp"' -Encoding UTF8
& icacls.exe $taskDir /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
$act1 = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\ProgramData\VulnTask\run.ps1'
$trg1 = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 5)
$prn1 = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$set1 = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
Register-ScheduledTask -TaskName 'VulnBackupTask' -Action $act1 -Trigger $trg1 -Principal $prn1 -Settings $set1 -Force | Out-Null
Write-Output "[+] VulnBackupTask registered (SYSTEM, writable run.ps1)"

# --- 7. DLL hijack scheduled task ---
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (Test-Path $csc) {
    $cs = @'
using System;
using System.Runtime.InteropServices;
public class Program {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr LoadLibrary(string lpFileName);
    public static void Main() {
        IntPtr h = LoadLibrary("helper.dll");
        System.Threading.Thread.Sleep(300);
        if (h != IntPtr.Zero) { Marshal.FreeLibrary(h); }
    }
}
'@
    Set-Content -Path 'C:\Program Files\VulnDll\app.cs' -Value $cs -Encoding ASCII
    & $csc /nologo /target:exe /out:'C:\Program Files\VulnDll\app.exe' 'C:\Program Files\VulnDll\app.cs' 2>&1 | Out-Null
    Remove-Item 'C:\Program Files\VulnDll\app.cs' -Force -ErrorAction SilentlyContinue
    & icacls.exe 'C:\ProgramData\VulnDll' /grant 'LAB\test.user:(OI)(CI)F' /T /Q 2>&1 | Out-Null
    if (Test-Path 'C:\Program Files\VulnDll\app.exe') {
        $act2 = New-ScheduledTaskAction -Execute 'C:\Program Files\VulnDll\app.exe' -WorkingDirectory 'C:\ProgramData\VulnDll'
        $trg2 = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 5)
        Register-ScheduledTask -TaskName 'VulnDllTask' -Action $act2 -Trigger $trg2 -Principal $prn1 -Settings $set1 -Force | Out-Null
        Write-Output "[+] VulnDllTask registered (SYSTEM, loads helper.dll from writable working dir)"
    } else { Write-Output "[!] csc compile failed; VulnDllTask not created" }
} else { Write-Output "[!] csc.exe not found; VulnDllTask skipped" }

# --- 8. gpupdate / verification ---
& gpupdate.exe /force 2>&1 | Out-Null
Write-Output ("[i] SRP DefaultLevel=" + (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers').DefaultLevel)
Write-Output ("[i] Defender RTP=" + (Get-MpComputerStatus).RealTimeProtectionEnabled)
Write-Output ("[i] WinRM=" + (Get-Service WinRM).Status + " RDP_Deny=" + (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server').fDenyTSConnections)
Write-Output "===WIN11_SETUP_DONE==="
try { Stop-Transcript | Out-Null } catch {}

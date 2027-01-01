$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\crteamer-adv-winserver.log'
try { Start-Transcript -Path $log -Append | Out-Null } catch {}
Import-Module ActiveDirectory, DnsServer -ErrorAction SilentlyContinue

function Ensure-ADUser {
    param([string]$Name,[string]$Password,[string]$OU,[string]$Description)
    $u = Get-ADUser -Filter "SamAccountName -eq '$Name'" -ErrorAction SilentlyContinue
    if (-not $u) {
        New-ADUser -Name $Name -SamAccountName $Name -UserPrincipalName "$Name@lab.local" -Path $OU `
            -AccountPassword (ConvertTo-SecureString $Password -AsPlainText -Force) -Enabled $true `
            -PasswordNeverExpires $true -ChangePasswordAtLogon $false -Description $Description | Out-Null
        Write-Output "[+] Created user $Name"
    } else {
        Set-ADAccountPassword -Identity $Name -NewPassword (ConvertTo-SecureString $Password -AsPlainText -Force) -Reset | Out-Null
        Enable-ADAccount -Identity $Name | Out-Null
        Set-ADUser -Identity $Name -PasswordNeverExpires $true -ChangePasswordAtLogon $false -Description $Description | Out-Null
        Write-Output "[=] Updated user $Name password/flags"
    }
}

$domainDN = 'DC=lab,DC=local'
$ouIT = 'OU=IT,DC=lab,DC=local'

# --- 1. Fix helpdesk and ensure known lab users ---
Ensure-ADUser -Name 'helpdesk' -Password 'Str0ng!Pass2026' -OU $ouIT -Description 'Helpdesk ACL chain account'
Ensure-ADUser -Name 'svc_web' -Password 'Web2026!' -OU $ouIT -Description 'Intranet web service account'
Ensure-ADUser -Name 'svc_krb' -Password 'Krb2026!' -OU $ouIT -Description 'Constrained delegation service account'
$helpdesk = Get-ADUser helpdesk -Properties Enabled,PasswordLastSet
Write-Output ("[i] helpdesk Enabled={0} PasswordLastSet={1}" -f $helpdesk.Enabled, $helpdesk.PasswordLastSet)

# --- 2. SPNs ---
$spns = @(
    @{User='svc_sql'; SPN='MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433'},
    @{User='svc_web'; SPN='HTTP/intranet.lab.local'},
    @{User='svc_web'; SPN='HTTP/portal.lab.local'},
    @{User='svc_krb'; SPN='HTTP/svc-krb.lab.local'}
)
foreach ($s in $spns) {
    & setspn.exe -A $s.SPN $s.User 2>$null | Out-Null
}
Write-Output "[+] SPNs ensured"
foreach ($u in 'svc_sql','svc_web','svc_krb') {
    $o = Get-ADUser $u -Properties ServicePrincipalName
    Write-Output ("    {0}: {1}" -f $u, (($o.ServicePrincipalName) -join ', '))
}

# --- 3. svc_legacy AS-REP roastable ---
Set-ADUser -Identity svc_legacy -Replace @{DoesNotRequirePreAuth=$true} -ErrorAction SilentlyContinue
Set-ADAccountPassword -Identity svc_legacy -NewPassword (ConvertTo-SecureString 'Legacy2026!' -AsPlainText -Force) -Reset | Out-Null
Set-ADUser -Identity svc_legacy -PasswordNeverExpires $true | Out-Null
Write-Output "[+] svc_legacy AS-REP roastable and password known"

# --- 4. Constrained Kerberos delegation for svc_krb ---
try {
    Set-ADUser -Identity svc_krb -Replace @{'msDS-AllowedToDelegateTo'=@('cifs/WIN11.lab.local','http/WIN11.lab.local','host/WIN11.lab.local')} -ErrorAction Stop
    Set-ADAccountControl -Identity svc_krb -TrustedToAuthForDelegation $true -ErrorAction Stop
    Write-Output "[+] svc_krb constrained delegation configured (protocol transition allowed)"
} catch {
    Write-Output "[!] svc_krb delegation setup error: $($_.Exception.Message)"
}

# --- 5. RBCD target computer WS02 and write permission on WIN11 ---
$ws02 = Get-ADComputer -Filter "SamAccountName -eq 'WS02$'" -ErrorAction SilentlyContinue
if (-not $ws02) {
    try {
        New-ADComputer -Name 'WS02' -SamAccountName 'WS02$' -Path 'OU=Workstations,DC=lab,DC=local' -Enabled $true -Description 'RBCD attacker-controlled computer' | Out-Null
    } catch { Write-Output "[!] New-ADComputer WS02: $($_.Exception.Message)" }
}
try {
    Set-ADAccountPassword -Identity 'WS02$' -NewPassword (ConvertTo-SecureString 'Wsq2026!' -AsPlainText -Force) -Reset -ErrorAction Stop
    Set-ADComputer -Identity WS02 -PasswordNeverExpires $true -ErrorAction Stop
} catch { Write-Output "[!] WS02 password setup: $($_.Exception.Message)" }
$win11DN = 'CN=WIN11,OU=Workstations,DC=lab,DC=local'
& dsacls.exe $win11DN /G "LAB\helpdesk:GW" 2>&1 | Out-Null
Write-Output "[+] Granted LAB\helpdesk GenericWrite on WIN11 computer object (RBCD path)"
$ws02o = Get-ADComputer WS02 -ErrorAction SilentlyContinue
Write-Output ("[i] WS02 present={0}" -f [bool]$ws02o)

# --- 6. MachineAccountQuota = 10 ---
try {
    Set-ADObject -Identity $domainDN -Replace @{'ms-DS-MachineAccountQuota'=10} -ErrorAction Stop
    $q = Get-ADObject -Identity $domainDN -Properties 'ms-DS-MachineAccountQuota'
    Write-Output ("[+] ms-DS-MachineAccountQuota={0}" -f $q.'ms-DS-MachineAccountQuota')
} catch { Write-Output "[!] MachineAccountQuota: $($_.Exception.Message)" }

# --- 7. DNS records pointing to Kali (10.0.2.3) ---
foreach ($n in 'portal','files','c2','intranet','svc-krb') {
    try {
        Get-DnsServerResourceRecord -ZoneName 'lab.local' -Name $n -RRType A -ErrorAction SilentlyContinue |
            Remove-DnsServerResourceRecord -ZoneName 'lab.local' -Force -ErrorAction SilentlyContinue
        Add-DnsServerResourceRecordA -ZoneName 'lab.local' -Name $n -IPv4Address '10.0.2.3' -ErrorAction Stop | Out-Null
        Write-Output "[+] DNS $n.lab.local -> 10.0.2.3"
    } catch { Write-Output "[!] DNS $n : $($_.Exception.Message)" }
}

# --- 8. SMB signing off for relay practice (server side) ---
try {
    Set-SmbServerConfiguration -RequireSecuritySignature $false -EnableSecuritySignature $true -Force -ErrorAction Stop
    Write-Output "[+] SMB server signing required = False"
} catch { Write-Output "[!] SMB server config: $($_.Exception.Message)" }

# --- 9. Block WinRM from Kali to force Win11 pivot ---
foreach ($port in 5985,5986) {
    $rn = "Block-Kali-WinRM-$port"
    if (-not (Get-NetFirewallRule -DisplayName $rn -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -DisplayName $rn -Direction Inbound -Action Block -Protocol TCP -LocalPort $port -RemoteAddress '10.0.2.3' -Profile Any | Out-Null
    }
}
Write-Output "[+] Firewall block rules for Kali -> DC WinRM installed"

# --- 10. JEA endpoint on DC ---
try {
    $jeaRoot = 'C:\ProgramData\JEA'
    $transcripts = Join-Path $jeaRoot 'Transcripts'
    New-Item -ItemType Directory -Force -Path $jeaRoot,$transcripts | Out-Null
    & icacls.exe $transcripts /grant '*S-1-1-0:(OI)(CI)F' /Q 2>&1 | Out-Null
    $modRoot = 'C:\Program Files\WindowsPowerShell\Modules\JEA-Helpdesk'
    $roleDir = Join-Path $modRoot 'RoleCapabilities'
    New-Item -ItemType Directory -Force -Path $roleDir | Out-Null
    if (-not (Test-Path "$modRoot\JEA-Helpdesk.psd1")) {
        New-ModuleManifest -Path "$modRoot\JEA-Helpdesk.psd1" -ModuleVersion '1.0.0' -GUID ([guid]::NewGuid()) -Author 'LAB' -Description 'JEA Helpdesk role module' | Out-Null
    }
    $psrc = Join-Path $roleDir 'Helpdesk.psrc'
    New-PSRoleCapabilityFile -Path $psrc -ModulesToImport ActiveDirectory -VisibleCmdlets @(
        'Get-ADUser','Get-ADComputer','Get-ADGroup','Get-ADGroupMember','Get-ADOrganizationalUnit','Get-ADDomain',
        'Get-Service','Get-Process','Get-Date','Get-Command','Get-Help','Select-Object','Where-Object','Format-Table','Format-List','Out-String','Measure-Object'
    ) -VisibleFunctions @('Get-ADUser','Get-ADComputer','Get-ADGroup','Get-ADGroupMember') -Force | Out-Null
    $pssc = Join-Path $jeaRoot 'JEA-Helpdesk.pssc'
    New-PSSessionConfigurationFile -Path $pssc -SessionType RestrictedRemoteServer -LanguageMode NoLanguage -RunAsVirtualAccount `
        -TranscriptDirectory $transcripts -RoleDefinitions @{ 'LAB\test.user' = @{ RoleCapabilities = 'Helpdesk' } } -Force | Out-Null
    Unregister-PSSessionConfiguration -Name 'JEA-Helpdesk' -Force -ErrorAction SilentlyContinue | Out-Null
    Register-PSSessionConfiguration -Name 'JEA-Helpdesk' -Path $pssc -Force -ErrorAction Stop | Out-Null
    Add-LocalGroupMember -Group 'Remote Management Users' -Member 'LAB\test.user' -ErrorAction SilentlyContinue
    Write-Output "[+] JEA endpoint JEA-Helpdesk registered"
} catch {
    Write-Output "[!] JEA setup error: $($_.Exception.Message)"
}

# --- 11. Ensure share and onboarding folder ---
New-Item -ItemType Directory -Force -Path 'C:\Shares\LabShare\Onboarding' | Out-Null
Write-Output "[+] C:\Shares\LabShare\Onboarding ready"

Write-Output "===AD_SETUP_DONE==="
try { Stop-Transcript | Out-Null } catch {}

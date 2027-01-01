Import-Module ActiveDirectory -ErrorAction SilentlyContinue
try { Set-ADAccountControl -Identity svc_legacy -DoesNotRequirePreAuth $true -ErrorAction Stop; Write-Output '[+] svc_legacy DoesNotRequirePreAuth=True' } catch { Write-Output "[!] svc_legacy flag: $($_.Exception.Message)" }
$u = Get-ADUser svc_legacy -Properties DoesNotRequirePreAuth,PasswordLastSet
Write-Output ("[i] svc_legacy ASREP={0} pwdLastSet={1}" -f $u.DoesNotRequirePreAuth, $u.PasswordLastSet)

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
    Remove-Item $psrc -Force -ErrorAction SilentlyContinue
    New-PSRoleCapabilityFile -Path $psrc -ModulesToImport ActiveDirectory -VisibleCmdlets @(
        'Get-ADUser','Get-ADComputer','Get-ADGroup','Get-ADGroupMember','Get-ADOrganizationalUnit','Get-ADDomain',
        'Get-Service','Get-Process','Get-Date','Get-Command','Get-Help','Select-Object','Where-Object','Format-Table','Format-List','Out-String','Measure-Object'
    ) -VisibleFunctions @('Get-ADUser','Get-ADComputer','Get-ADGroup','Get-ADGroupMember') | Out-Null
    $pssc = Join-Path $jeaRoot 'JEA-Helpdesk.pssc'
    Remove-Item $pssc -Force -ErrorAction SilentlyContinue
    New-PSSessionConfigurationFile -Path $pssc -SessionType RestrictedRemoteServer -LanguageMode NoLanguage -RunAsVirtualAccount `
        -TranscriptDirectory $transcripts -RoleDefinitions @{ 'LAB\test.user' = @{ RoleCapabilities = 'Helpdesk' } } | Out-Null
    Unregister-PSSessionConfiguration -Name 'JEA-Helpdesk' -Force -ErrorAction SilentlyContinue | Out-Null
    Register-PSSessionConfiguration -Name 'JEA-Helpdesk' -Path $pssc -Force -ErrorAction Stop | Out-Null
    Add-LocalGroupMember -Group 'Remote Management Users' -Member 'LAB\test.user' -ErrorAction SilentlyContinue
    Write-Output '[+] JEA endpoint JEA-Helpdesk registered'
    Get-PSSessionConfiguration -Name 'JEA-Helpdesk' | Select-Object Name,State,RunAsUser,SecurityDescriptorSddl | Format-List | Out-String
} catch {
    Write-Output "[!] JEA fix error: $($_.Exception.Message)"
}

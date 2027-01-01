#requires -Version 5.1
<#
.SYNOPSIS
    CRTeamer Advanced Lab - VirtualBox builder (Windows host).

.DESCRIPTION
    Creates the three lab VMs (WinServer25, Win11, Kali), installs Windows from ISO
    using VirtualBox unattended install, and provisions the lab via GuestControl.
    Kali is built by cloning the official Kali VirtualBox image VDI (recommended) or
    by an experimental unattended Debian-preseed install from ISO.

    See build/README.md for prerequisites, usage and known limitations.
#>
[CmdletBinding()]
param(
    [string]$ServerIso = "",
    [string]$Win11Iso = "",
    [string]$KaliIso = "",
    [string]$KaliVdi = "",
    [string]$KaliVdiUser = "",
    [string]$KaliVdiPassword = "kali",
    [string]$WorkDir = "",
    [string]$NatNetwork = "NAT1",
    [string]$IntNet = "LAB-INT",
    [string]$LabPassword = "Password123!",
    [string]$ServerHostname = "WIN-AHEKOF54CB1",
    [string]$Win11Hostname = "WIN11",
    [string]$KaliHostname = "kali",
    [string]$WinLocalUser = "vboxuser",
    [string]$KaliUser = "kali",
    [string]$ServerLocale = "",
    [string]$ServerCountry = "",
    [string]$ServerTimeZone = "UTC",
    [string]$Win11Locale = "",
    [string]$Win11Country = "",
    [string]$Win11TimeZone = "UTC",
    [int]$ServerImageIndex = 0,
    [int]$Win11ImageIndex = 0,
    [int]$ServerMemMB = 6144,
    [int]$Win11MemMB = 4096,
    [int]$KaliMemMB = 6144,
    [int]$ServerCpus = 2,
    [int]$Win11Cpus = 2,
    [int]$KaliCpus = 2,
    [switch]$SkipServer,
    [switch]$SkipWin11,
    [switch]$SkipKali,
    [switch]$SkipProvision,
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

if (-not $WorkDir) { $WorkDir = Join-Path $PSScriptRoot "output" }
if (-not $KaliVdiUser) { $KaliVdiUser = $KaliUser }

$Root = Split-Path $PSScriptRoot -Parent
$ProvisionDir = Join-Path $PSScriptRoot "provision"
$AdvancedDir = Join-Path $Root "advanced-setup"
$VBox = $null
foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ($base) {
        $cand = Join-Path $base "Oracle\VirtualBox\VBoxManage.exe"
        if (Test-Path -LiteralPath $cand) { $VBox = $cand; break }
    }
}
if (-not $VBox) {
    $cmd = Get-Command "VBoxManage.exe" -ErrorAction SilentlyContinue
    if ($cmd) { $VBox = $cmd.Source }
}
if (-not $VBox) { throw "VBoxManage.exe not found. Install VirtualBox 7.2+ first." }

if (-not (Test-Path -LiteralPath $WorkDir)) {
    New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
}
$LogFile = Join-Path $WorkDir "build.log"

function Log {
    param([string]$Message)
    $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Message
    Write-Host $line
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
}

function Quote-Posix {
    param([string]$Text)
    return "'" + $Text.Replace("'", "'\''") + "'"
}

function RunVBox {
    param([string[]]$Arguments, [switch]$AllowFail)
    $display = "VBoxManage " + ($Arguments -join " ")
    Log $display
    if ($DryRun) { return @() }
    $out = & $VBox @Arguments 2>&1
    $code = $LASTEXITCODE
    if ($out) {
        foreach ($l in @($out)) {
            if ($null -ne $l) { Log ("  " + ([string]$l).TrimEnd()) }
        }
    }
    if ($code -ne 0 -and -not $AllowFail) {
        throw "VBoxManage failed (exit $code): $display"
    }
    return $out
}

function Get-IsoMeta {
    param([string]$Path, [string]$Label)
    if (-not $Path) { throw "$Label ISO path is required (or use -Skip...)." }
    if (-not (Test-Path -LiteralPath $Path)) { throw "$Label ISO not found: $Path" }
    Log "[*] Detecting $Label ISO: $Path"
    $raw = & $VBox unattended detect "--iso=$Path" 2>&1
    $text = (@($raw) | Out-String)
    $supported = $text -match 'Unattended installation supported\s*=\s*yes'
    $lang = "en-US"
    if ($text -match 'OS Languages\s*=\s*([^\r\n]+)') {
        $candidate = (($Matches[1].Trim() -split '[,;\s]+')[0]).Trim()
        if ($candidate -match '^[a-z]{2}-[A-Z]{2}$') { $lang = $candidate }
    }
    Log "[+] $Label ISO: language=$lang unattended-supported=$supported"
    if (-not $supported) {
        $detail = ($text -replace "`r", "" -replace "`n", " | ")
        throw "$Label ISO is not supported by VirtualBox unattended install: $Path ($detail)"
    }
    return [pscustomobject]@{ Language = $lang; Supported = $supported; Raw = $text }
}

function Resolve-ImageIndex {
    param([string]$Raw, [string]$Pattern, [int]$Explicit, [int]$Fallback, [string]$Label)
    if ($Explicit -gt 0) {
        Log "[+] $Label image index (explicit): $Explicit"
        return $Explicit
    }
    $m = [regex]::Match($Raw, $Pattern)
    if ($m.Success) {
        $idx = [int]$m.Groups[1].Value
        Log "[+] $Label image index (auto): $idx"
        return $idx
    }
    Log "[!] $Label image index not resolved from ISO metadata; using fallback $Fallback"
    return $Fallback
}

function Resolve-Locale {
    param([string]$Override, [string]$IsoLanguage, [string]$Label)
    if ($Override) { $loc = $Override } else { $loc = $IsoLanguage.Replace("-", "_") }
    Log "[+] $Label unattended locale: $loc"
    return $loc
}

function Resolve-Country {
    param([string]$Override, [string]$IsoLanguage)
    if ($Override) { return $Override }
    $parts = $IsoLanguage -split "-"
    if ($parts.Count -ge 2) { return $parts[1] }
    return "US"
}

function Ensure-NatNetwork {
    if ($DryRun) {
        Log "[plan] ensure NAT network $NatNetwork (10.0.2.0/24, DHCP on) + port-forward 2223->10.0.2.3:22"
        return
    }
    $raw = & $VBox natnetwork list 2>&1
    $text = (@($raw) | Out-String)
    $pattern = "(?m)^Name:\s+" + [regex]::Escape($NatNetwork) + "\s*$"
    if ($text -notmatch $pattern) {
        RunVBox @("natnetwork", "add", "--netname", $NatNetwork, "--network", "10.0.2.0/24", "--dhcp", "on", "--enable")
    } else {
        Log "[=] NAT network exists: $NatNetwork"
    }
    RunVBox @("natnetwork", "enable", "--netname", $NatNetwork) -AllowFail | Out-Null
    RunVBox @("natnetwork", "modify", "--netname", $NatNetwork, "--port-forward-4", "kali-ssh:tcp:[]:2223:[10.0.2.3]:22") -AllowFail | Out-Null
}

function New-UnattendedVm {
    param(
        [string]$Name,
        [string]$OsType,
        [int]$MemoryMB,
        [int]$Cpus,
        [int]$DiskGB,
        [string]$Iso,
        [int]$ImageIndex,
        [string]$Hostname,
        [string]$Firmware = "bios",
        [switch]$Tpm,
        [switch]$InternalNic,
        [string]$GuestUser,
        [string]$GuestPass,
        [string]$Locale,
        [string]$Country,
        [string]$TimeZone
    )
    if ($DryRun) {
        $nic2 = if ($InternalNic) { "NIC2=$IntNet" } else { "NIC2=none" }
        Log "[plan] create VM $Name ($OsType, ${MemoryMB}MB, ${Cpus} CPU, ${DiskGB}GB, NIC1=$NatNetwork, $nic2, firmware=$Firmware, tpm=$($Tpm.IsPresent), iso=$Iso, image-index=$ImageIndex, locale=$Locale, country=$Country, tz=$TimeZone)"
        return $true
    }
    $vmsText = (& $VBox list vms 2>&1 | Out-String)
    if ($vmsText -match ('(?m)^"' + [regex]::Escape($Name) + '"')) {
        if ($Force) {
            RunVBox @("unregistervm", $Name, "--delete")
        } else {
            Log "[=] VM already exists, skipping create: $Name (use -Force to recreate)"
            return $false
        }
    }
    $vmRoot = Join-Path $WorkDir "vms"
    New-Item -ItemType Directory -Force -Path (Join-Path $vmRoot $Name) | Out-Null
    RunVBox @("createvm", "--name", $Name, "--ostype", $OsType, "--register", "--basefolder", $vmRoot)
    $mod = @(
        "modifyvm", $Name, "--memory", "$MemoryMB", "--cpus", "$Cpus", "--ioapic", "on",
        "--firmware", $Firmware, "--audio-enabled", "off", "--rtc-use-utc", "on",
        "--nic1", "natnetwork", "--nat-network1", $NatNetwork, "--cableconnected1", "on",
        "--graphicscontroller", "vmsvga", "--clipboard-mode", "bidirectional"
    )
    if ($InternalNic) {
        $mod += @("--nic2", "intnet", "--intnet2", $IntNet, "--cableconnected2", "on")
    } else {
        $mod += @("--nic2", "none")
    }
    if ($Tpm) { $mod += @("--tpm-type", "2.0") }
    RunVBox $mod
    RunVBox @("storagectl", $Name, "--name", "SATA", "--add", "sata", "--controller", "IntelAhci", "--bootable", "on", "--portcount", "2")
    $disk = Join-Path $vmRoot "$Name\$Name.vdi"
    RunVBox @("createmedium", "disk", "--filename", $disk, "--size", "$($DiskGB * 1024)", "--format", "VDI")
    RunVBox @("storageattach", $Name, "--storagectl", "SATA", "--port", "0", "--device", "0", "--type", "hdd", "--medium", $disk)
    $un = @(
        "unattended", "install", $Name, "--iso=$Iso",
        "--user", $GuestUser, "--user-password", $GuestPass,
        "--admin-password", $GuestPass, "--full-user-name", "Lab User",
        "--locale", $Locale, "--country", $Country, "--time-zone", $TimeZone,
        "--hostname", $Hostname, "--install-additions", "--start-vm", "headless"
    )
    if ($ImageIndex -gt 0) { $un += "--image-index=$ImageIndex" }
    RunVBox $un
    Log "[+] Unattended install started: $Name"
    return $true
}

function New-KaliFromVdi {
    param([string]$VdiPath)
    if (-not $VdiPath) { throw "Kali VDI path is required." }
    if (-not (Test-Path -LiteralPath $VdiPath)) { throw "Kali VDI not found: $VdiPath" }
    if ($DryRun) {
        Log "[plan] clone Kali VDI '$VdiPath' -> $WorkDir\vms\Kali\Kali.vdi; create VM Kali (Debian_64, ${KaliMemMB}MB, ${KaliCpus} CPU, NIC1=$NatNetwork, NIC2=none); start headless"
        return $true
    }
    $vmsText = (& $VBox list vms 2>&1 | Out-String)
    if ($vmsText -match '(?m)^"Kali"') {
        if ($Force) {
            RunVBox @("unregistervm", "Kali", "--delete")
        } else {
            Log "[=] VM already exists, skipping create: Kali (use -Force to recreate)"
            return $false
        }
    }
    $vmRoot = Join-Path $WorkDir "vms"
    New-Item -ItemType Directory -Force -Path (Join-Path $vmRoot "Kali") | Out-Null
    RunVBox @("createvm", "--name", "Kali", "--ostype", "Debian_64", "--register", "--basefolder", $vmRoot)
    RunVBox @(
        "modifyvm", "Kali", "--memory", "$KaliMemMB", "--cpus", "$KaliCpus", "--ioapic", "on",
        "--firmware", "bios", "--audio-enabled", "off", "--rtc-use-utc", "on",
        "--nic1", "natnetwork", "--nat-network1", $NatNetwork, "--cableconnected1", "on",
        "--nic2", "none", "--graphicscontroller", "vmsvga", "--vram", "128",
        "--clipboard-mode", "bidirectional"
    )
    RunVBox @("storagectl", "Kali", "--name", "SATA", "--add", "sata", "--controller", "IntelAhci", "--bootable", "on", "--portcount", "2")
    $disk = Join-Path $vmRoot "Kali\Kali.vdi"
    RunVBox @("clonemedium", "disk", $VdiPath, $disk, "--format", "VDI")
    RunVBox @("storageattach", "Kali", "--storagectl", "SATA", "--port", "0", "--device", "0", "--type", "hdd", "--medium", $disk)
    RunVBox @("startvm", "Kali", "--type", "headless")
    Log "[+] Kali VM cloned from VDI and started"
    return $true
}

function Test-WinGuest {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain = "")
    if ($DryRun) { return $true }
    $a = @("guestcontrol", $Vm, "run", "--username", $User, "--password", $Pass)
    if ($Domain) { $a += @("--domain", $Domain) }
    $a += @("--exe", "C:\Windows\System32\cmd.exe", "--wait-stdout", "--wait-stderr", "--timeout=15000", "--", "/c", "echo", "READY")
    try {
        $o = & $VBox @a 2>&1
        return ($LASTEXITCODE -eq 0 -and ((@($o) | Out-String) -match "READY"))
    } catch { return $false }
}

function Wait-WinGuest {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain = "", [int]$TimeoutMin = 45)
    if ($DryRun) { Log "[plan] wait for Windows guest readiness: $Vm ($User)"; return }
    Log "[*] Waiting for Windows guest: $Vm ($User) up to $TimeoutMin min"
    $deadline = (Get-Date).AddMinutes($TimeoutMin)
    $lastLog = Get-Date
    while ((Get-Date) -lt $deadline) {
        if (Test-WinGuest -Vm $Vm -User $User -Pass $Pass -Domain $Domain) {
            Log "[+] Guest ready: $Vm ($User)"
            return
        }
        if (((Get-Date) - $lastLog).TotalSeconds -ge 60) {
            Log "[*] Still waiting for $Vm ($User)..."
            $lastLog = Get-Date
        }
        Start-Sleep -Seconds 15
    }
    throw "Windows guest not ready after $TimeoutMin min: $Vm ($User)"
}

function Wait-WinGuestAfterReboot {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain = "", [int]$TimeoutMin = 45)
    if ($DryRun) { Log "[plan] wait 45s for reboot, then wait for guest $Vm ($Domain\$User)"; return }
    Log "[*] Reboot triggered; sleeping 45s before waiting for $Vm ($Domain\$User)"
    Start-Sleep -Seconds 45
    Wait-WinGuest -Vm $Vm -User $User -Pass $Pass -Domain $Domain -TimeoutMin $TimeoutMin
}

function Test-LinuxGuest {
    param([string]$Vm, [string]$User, [string]$Pass)
    if ($DryRun) { return $true }
    try {
        $o = & $VBox guestcontrol $Vm run --username $User --password $Pass --exe "/bin/echo" --wait-stdout --wait-stderr --timeout=15000 -- "READY" 2>&1
        return ($LASTEXITCODE -eq 0 -and ((@($o) | Out-String) -match "READY"))
    } catch { return $false }
}

function Wait-LinuxGuestAny {
    param([string]$Vm, [object[]]$Credentials, [int]$TimeoutMin = 45)
    if ($DryRun) {
        $names = ($Credentials | ForEach-Object { $_.User }) -join ", "
        Log "[plan] wait for Linux guest readiness: $Vm ($names)"
        return $Credentials[0]
    }
    Log ("[*] Waiting for Linux guest: $Vm (" + (($Credentials | ForEach-Object { $_.User }) -join ", ") + ") up to $TimeoutMin min")
    $deadline = (Get-Date).AddMinutes($TimeoutMin)
    $lastLog = Get-Date
    while ((Get-Date) -lt $deadline) {
        foreach ($c in $Credentials) {
            if (Test-LinuxGuest -Vm $Vm -User $c.User -Pass $c.Pass) {
                Log "[+] Linux guest ready: $Vm ($($c.User))"
                return $c
            }
        }
        if (((Get-Date) - $lastLog).TotalSeconds -ge 60) {
            Log "[*] Still waiting for $Vm..."
            $lastLog = Get-Date
        }
        Start-Sleep -Seconds 15
    }
    throw "Linux guest not ready after $TimeoutMin min: $Vm"
}

function Copy-ToWinGuest {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain, [string]$LocalFile, [string]$GuestFile)
    $a = @("guestcontrol", $Vm, "copyto", "--username", $User, "--password", $Pass)
    if ($Domain) { $a += @("--domain", $Domain) }
    $a += @($LocalFile, $GuestFile)
    RunVBox $a | Out-Null
}

function Copy-ToLinuxGuest {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$LocalFile, [string]$GuestFile)
    RunVBox @("guestcontrol", $Vm, "copyto", "--username", $User, "--password", $Pass, $LocalFile, $GuestFile) | Out-Null
}

function Invoke-WinScript {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain, [string]$ScriptPath, [int]$TimeoutSec = 300, [switch]$AllowFail)
    $a = @("guestcontrol", $Vm, "run", "--username", $User, "--password", $Pass)
    if ($Domain) { $a += @("--domain", $Domain) }
    $a += @(
        "--exe", "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe",
        "--wait-stdout", "--wait-stderr", "--timeout=$($TimeoutSec * 1000)", "--",
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $ScriptPath
    )
    RunVBox $a -AllowFail:$AllowFail | Out-Null
}

function Invoke-KaliScript {
    param(
        [string]$Vm, [string]$LoginUser, [string]$LoginPass, [string]$Command,
        [int]$TimeoutSec = 600, [switch]$AllowFail
    )
    if ($LoginUser -eq "root") {
        $line = "bash -lc " + (Quote-Posix $Command)
    } else {
        $line = "printf '%s\n' " + (Quote-Posix $LoginPass) + " | sudo -S -p '' bash -lc " + (Quote-Posix $Command)
    }
    $a = @(
        "guestcontrol", $Vm, "run", "--username", $LoginUser, "--password", $LoginPass,
        "--exe", "/bin/bash", "--wait-stdout", "--wait-stderr", "--timeout=$($TimeoutSec * 1000)",
        "--", "-lc", $line
    )
    RunVBox $a -AllowFail:$AllowFail | Out-Null
}

function Copy-BundleAndExpand {
    param([string]$Vm, [string]$User, [string]$Pass, [string]$Domain, [string[]]$Files, [string]$BundleTag)
    if ($DryRun) {
        Log "[plan] bundle+expand $BundleTag for $Vm ($($Files.Count) files)"
        return
    }
    $stage = Join-Path $WorkDir "bundle-$BundleTag"
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    foreach ($f in $Files) {
        if (-not (Test-Path -LiteralPath $f)) { throw "Bundle file missing: $f" }
        Copy-Item -LiteralPath $f -Destination (Join-Path $stage (Split-Path $f -Leaf)) -Force
    }
    $zip = Join-Path $WorkDir "$BundleTag-bundle.zip"
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip -Force
    Copy-ToWinGuest -Vm $Vm -User $User -Pass $Pass -Domain $Domain -LocalFile (Join-Path $ProvisionDir "unzip.ps1") -GuestFile "C:\Windows\Temp\unzip.ps1"
    Copy-ToWinGuest -Vm $Vm -User $User -Pass $Pass -Domain $Domain -LocalFile $zip -GuestFile "C:\Windows\Temp\crteamer-bundle.zip"
    Invoke-WinScript -Vm $Vm -User $User -Pass $Pass -Domain $Domain -ScriptPath "C:\Windows\Temp\unzip.ps1" -TimeoutSec 120
    Log "[+] Bundle copied and expanded on $Vm"
}

function Copy-KaliFiles {
    param([string]$Vm, [string]$User, [string]$Pass)
    $map = [ordered]@{
        (Join-Path $ProvisionDir "kali-network.sh") = "/tmp/kali-network.sh"
        (Join-Path $ProvisionDir "kali-finish.sh") = "/tmp/kali-finish.sh"
        (Join-Path $AdvancedDir "kali\30-kali-setup.sh") = "/tmp/30-kali-setup.sh"
        (Join-Path $AdvancedDir "kali\48-healthcheck.sh") = "/tmp/48-healthcheck.sh"
        (Join-Path $AdvancedDir "payloads\helper.c") = "/tmp/helper.c"
        (Join-Path $AdvancedDir "payloads\svc_imp.c") = "/tmp/svc_imp.c"
        (Join-Path $AdvancedDir "initial-access\lnk-test.ps1") = "/tmp/lnk-test.ps1"
        (Join-Path $AdvancedDir "initial-access\Onboarding_Form.hta") = "/tmp/Onboarding_Form.hta"
    }
    foreach ($src in $map.Keys) {
        if (-not (Test-Path -LiteralPath $src)) { throw "Kali bundle file missing: $src" }
        Copy-ToLinuxGuest -Vm $Vm -User $User -Pass $Pass -LocalFile $src -GuestFile $map[$src]
    }
    Log "[+] Kali scripts/payload sources copied to $Vm"
}

function Invoke-KaliProvisioning {
    param([string]$Vm, [object]$Cred, [string]$KaliUser)
    $loginUser = $Cred.User
    $loginPass = $Cred.Pass
    Log "[*] Kali: configuring static lab IP 10.0.2.3"
    Invoke-KaliScript -Vm $Vm -LoginUser $loginUser -LoginPass $loginPass -Command "bash /tmp/kali-network.sh" -TimeoutSec 120
    Log "[*] Kali: running 30-kali-setup.sh (apt, nginx, sliver, tools; this can take 10-20 min)"
    Invoke-KaliScript -Vm $Vm -LoginUser $loginUser -LoginPass $loginPass -Command "env LAB_USER=$(Quote-Posix $KaliUser) bash /tmp/30-kali-setup.sh" -TimeoutSec 1800 -AllowFail
    Log "[*] Kali: running kali-finish.sh (staging, helper builds, sliver listener)"
    Invoke-KaliScript -Vm $Vm -LoginUser $loginUser -LoginPass $loginPass -Command "env LAB_USER=$(Quote-Posix $KaliUser) bash /tmp/kali-finish.sh" -TimeoutSec 300 -AllowFail
    Log "[*] Kali: running healthcheck (best effort)"
    Invoke-KaliScript -Vm $Vm -LoginUser $loginUser -LoginPass $loginPass -Command "bash /tmp/48-healthcheck.sh" -TimeoutSec 120 -AllowFail
    Log "[+] Kali provisioning finished"
}

# ---------------------------------------------------------------------------
Log "=== CRTeamer Lab build started (DryRun=$DryRun) ==="
Log "VBoxManage: $VBox"
Log "Repo root: $Root"
Log "WorkDir: $WorkDir"

$serverFiles = @(
    (Join-Path $ProvisionDir "winserver-stage1.ps1"),
    (Join-Path $ProvisionDir "winserver-stage2.ps1"),
    (Join-Path $ProvisionDir "unzip.ps1"),
    (Join-Path $ProvisionDir "srp-gpo.zip"),
    (Join-Path $AdvancedDir "winserver\10-ad-setup.ps1"),
    (Join-Path $AdvancedDir "winserver\11-ad-fix.ps1"),
    (Join-Path $AdvancedDir "winserver\12b-adcs-config.ps1"),
    (Join-Path $AdvancedDir "winserver\16-fix-web-enroll.ps1"),
    (Join-Path $AdvancedDir "winserver\18-rbcd.ps1"),
    (Join-Path $AdvancedDir "winserver\36-internal-net-config.ps1"),
    (Join-Path $AdvancedDir "initial-access\lnk-test.ps1"),
    (Join-Path $AdvancedDir "initial-access\Onboarding_Form.hta")
)
$win11Files = @(
    (Join-Path $ProvisionDir "win11-stage1.ps1"),
    (Join-Path $ProvisionDir "win11-extra.ps1"),
    (Join-Path $ProvisionDir "unzip.ps1"),
    (Join-Path $AdvancedDir "win11\20-win11-setup.ps1"),
    (Join-Path $AdvancedDir "win11\21-win11-dll-fix.ps1"),
    (Join-Path $AdvancedDir "win11\37-internal-net-config.ps1")
)

# Preflight bundle file check (even in DryRun) so missing repo files fail fast.
foreach ($f in @($serverFiles + $win11Files + @(
    (Join-Path $ProvisionDir "kali-network.sh"),
    (Join-Path $ProvisionDir "kali-finish.sh"),
    (Join-Path $AdvancedDir "kali\30-kali-setup.sh"),
    (Join-Path $AdvancedDir "kali\48-healthcheck.sh"),
    (Join-Path $AdvancedDir "payloads\helper.c"),
    (Join-Path $AdvancedDir "payloads\svc_imp.c")
))) {
    if (-not (Test-Path -LiteralPath $f)) { throw "Required repo file missing: $f" }
}

Ensure-NatNetwork
$serverBundleReady = $false

# ---------------- Windows Server 2025 (DC) ----------------
if (-not $SkipServer) {
    Log "--- Stage: WinServer25 (DC) ---"
    $srvMeta = Get-IsoMeta -Path $ServerIso -Label "Server"
    $srvLang = $srvMeta.Language
    $srvLocale = Resolve-Locale -Override $ServerLocale -IsoLanguage $srvLang -Label "Server"
    $srvCountry = Resolve-Country -Override $ServerCountry -IsoLanguage $srvLang
    $srvIndex = Resolve-ImageIndex -Raw $srvMeta.Raw -Pattern 'Image #(\d+)\s*=\s*Windows Server[^\r\n]*\(Desktop Experience\)' -Explicit $ServerImageIndex -Fallback 2 -Label "Server"
    $created = New-UnattendedVm -Name "WinServer25" -OsType "Windows2022_64" -MemoryMB $ServerMemMB -Cpus $ServerCpus -DiskGB 60 `
        -Iso $ServerIso -ImageIndex $srvIndex -Hostname $ServerHostname -Firmware "bios" -InternalNic `
        -GuestUser $WinLocalUser -GuestPass $LabPassword -Locale $srvLocale -Country $srvCountry -TimeZone $ServerTimeZone
    if ($created -and -not $SkipProvision) {
        Wait-WinGuest -Vm "WinServer25" -User $WinLocalUser -Pass $LabPassword -TimeoutMin 45
        Copy-BundleAndExpand -Vm "WinServer25" -User $WinLocalUser -Pass $LabPassword -Domain "" -Files $serverFiles -BundleTag "winserver"
        $serverBundleReady = $true
        Log "[*] WinServer stage 1: network + AD DS forest promotion (reboot expected)"
        Invoke-WinScript -Vm "WinServer25" -User $WinLocalUser -Pass $LabPassword -Domain "" -ScriptPath "C:\Windows\Temp\crteamer\winserver-stage1.ps1" -TimeoutSec 600 -AllowFail
        Wait-WinGuestAfterReboot -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -TimeoutMin 40
        Log "[*] WinServer stage 2: OU/users/ACL/DCSync/share/GPO/initial-access"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\winserver-stage2.ps1" -TimeoutSec 600
        Log "[*] WinServer: AD extras (SPNs, delegation, WS02, DNS, SMB, JEA)"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\10-ad-setup.ps1" -TimeoutSec 300
        Log "[*] WinServer: JEA/svc_legacy fix"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\11-ad-fix.ps1" -TimeoutSec 180
        Log "[*] WinServer: ADCS install + User template ESC1 (may take 10-20 min)"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\12b-adcs-config.ps1" -TimeoutSec 1200
        Log "[*] WinServer: CertSrv HTTP/Windows auth for ESC8"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\16-fix-web-enroll.ps1" -TimeoutSec 180
        Log "[*] WinServer: internal segment site (10.10.0.4:8080) + flags"
        Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\36-internal-net-config.ps1" -TimeoutSec 240
        Log "[+] WinServer25 provisioning complete"
    }
}

# ---------------- Windows 11 ----------------
if (-not $SkipWin11) {
    Log "--- Stage: Win11 client ---"
    $w11Meta = Get-IsoMeta -Path $Win11Iso -Label "Win11"
    $w11Lang = $w11Meta.Language
    $w11Locale = Resolve-Locale -Override $Win11Locale -IsoLanguage $w11Lang -Label "Win11"
    $w11Country = Resolve-Country -Override $Win11Country -IsoLanguage $w11Lang
    $w11Index = Resolve-ImageIndex -Raw $w11Meta.Raw -Pattern 'Image #(\d+)\s*=\s*Windows 11 Pro \(' -Explicit $Win11ImageIndex -Fallback 4 -Label "Win11"
    $created = New-UnattendedVm -Name "Win11" -OsType "Windows11_64" -MemoryMB $Win11MemMB -Cpus $Win11Cpus -DiskGB 80 `
        -Iso $Win11Iso -ImageIndex $w11Index -Hostname $Win11Hostname -Firmware "efi" -Tpm -InternalNic `
        -GuestUser $WinLocalUser -GuestPass $LabPassword -Locale $w11Locale -Country $w11Country -TimeZone $Win11TimeZone
    if ($created -and -not $SkipProvision) {
        Wait-WinGuest -Vm "Win11" -User $WinLocalUser -Pass $LabPassword -TimeoutMin 45
        Copy-BundleAndExpand -Vm "Win11" -User $WinLocalUser -Pass $LabPassword -Domain "" -Files $win11Files -BundleTag "win11"
        Log "[*] Win11 stage 1: network + domain join (reboot expected)"
        Invoke-WinScript -Vm "Win11" -User $WinLocalUser -Pass $LabPassword -Domain "" -ScriptPath "C:\Windows\Temp\crteamer\win11-stage1.ps1" -TimeoutSec 600 -AllowFail
        Wait-WinGuestAfterReboot -Vm "Win11" -User "Administrator" -Pass $LabPassword -Domain "LAB" -TimeoutMin 40
        Log "[*] Win11: privesc services, tasks, DLL hijack, firewall, logging"
        Invoke-WinScript -Vm "Win11" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\20-win11-setup.ps1" -TimeoutSec 300
        Invoke-WinScript -Vm "Win11" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\21-win11-dll-fix.ps1" -TimeoutSec 180
        Log "[*] Win11: service boot fixes (VulnSvc/DEMAND_START/WinRM AUTO) + VulnSvc weak ACL"
        Invoke-WinScript -Vm "Win11" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\win11-extra.ps1" -TimeoutSec 180
        Log "[*] Win11: internal segment IP (10.10.0.5) + flags + PS logging"
        Invoke-WinScript -Vm "Win11" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\37-internal-net-config.ps1" -TimeoutSec 240
        Log "[+] Win11 provisioning complete"
        if ($serverBundleReady) {
            Log "[*] WinServer final: RBCD (WIN11 -> WS02; requires WIN11 computer object)"
            Invoke-WinScript -Vm "WinServer25" -User "Administrator" -Pass $LabPassword -Domain "LAB" -ScriptPath "C:\Windows\Temp\crteamer\18-rbcd.ps1" -TimeoutSec 180
        }
    }
}

# ---------------- Kali ----------------
if (-not $SkipKali) {
    if ($KaliVdi) {
        Log "--- Stage: Kali (official VirtualBox VDI clone) ---"
        $created = New-KaliFromVdi -VdiPath $KaliVdi
        if ($created -and -not $SkipProvision) {
            $cred = Wait-LinuxGuestAny -Vm "Kali" -Credentials @([pscustomobject]@{ User = $KaliVdiUser; Pass = $KaliVdiPassword }) -TimeoutMin 30
            Copy-KaliFiles -Vm "Kali" -User $cred.User -Pass $cred.Pass
            Invoke-KaliProvisioning -Vm "Kali" -Cred $cred -KaliUser $KaliUser
        }
    } elseif ($KaliIso) {
        Log "--- Stage: Kali (experimental unattended ISO install) ---"
        $kaliMeta = Get-IsoMeta -Path $KaliIso -Label "Kali"
        $kLocale = Resolve-Locale -Override "" -IsoLanguage $kaliMeta.Language -Label "Kali"
        $kCountry = Resolve-Country -Override "" -IsoLanguage $kaliMeta.Language
        $created = New-UnattendedVm -Name "Kali" -OsType "Debian_64" -MemoryMB $KaliMemMB -Cpus $KaliCpus -DiskGB 50 `
            -Iso $KaliIso -ImageIndex 0 -Hostname $KaliHostname -Firmware "bios" `
            -GuestUser $KaliUser -GuestPass $LabPassword -Locale $kLocale -Country $kCountry -TimeZone "UTC"
        if ($created -and -not $SkipProvision) {
            $cred = Wait-LinuxGuestAny -Vm "Kali" -Credentials @(
                [pscustomobject]@{ User = "root"; Pass = $LabPassword },
                [pscustomobject]@{ User = $KaliUser; Pass = $LabPassword }
            ) -TimeoutMin 45
            Copy-KaliFiles -Vm "Kali" -User $cred.User -Pass $cred.Pass
            Invoke-KaliProvisioning -Vm "Kali" -Cred $cred -KaliUser $KaliUser
        }
    } else {
        throw "Kali stage needs -KaliVdi (recommended: official Kali VirtualBox image VDI) or -KaliIso (experimental), or use -SkipKali."
    }
}

Log "=== BUILD COMPLETE ==="
Log "VMs: WinServer25 (LAB\Administrator / $LabPassword), Win11 (LAB\Administrator or local $WinLocalUser), Kali (user $KaliUser; official image default password is '$KaliVdiPassword' unless changed)"
Log "Next: verify in VirtualBox Manager, then take clean snapshots with VMs powered off (avoid VBoxManage snapshot --live)."
Log "Kali healthcheck: bash /tmp/48-healthcheck.sh (or advanced-setup/kali/48-healthcheck.sh)"

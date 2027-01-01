Import-Module ActiveDirectory -ErrorAction SilentlyContinue
try {
    $ws02 = Get-ADComputer WS02 -ErrorAction Stop
    $win11 = Get-ADComputer WIN11 -ErrorAction Stop
    Set-ADComputer -Identity WIN11 -PrincipalsAllowedToDelegateToAccount $ws02 -ErrorAction Stop
    $check = Get-ADComputer WIN11 -Properties 'msDS-AllowedToActOnBehalfOfOtherIdentity'
    $len = 0
    if ($check.'msDS-AllowedToActOnBehalfOfOtherIdentity') { $len = $check.'msDS-AllowedToActOnBehalfOfOtherIdentity'.Length }
    Write-Output ("[+] RBCD set WIN11$ -> WS02$; attribute bytes=" + $len)
} catch { Write-Output ("[!] RBCD ERR: " + $_.Exception.Message) }
& dsacls.exe 'CN=WIN11,OU=Workstations,DC=lab,DC=local' 2>&1 | Select-String 'WS02|helpdesk' | ForEach-Object { Write-Output ("DSACLS: " + $_.Line.Trim()) }

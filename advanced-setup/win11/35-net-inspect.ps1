Get-NetAdapter | Select-Object Name,InterfaceDescription,Status,ifIndex | Format-Table -AutoSize | Out-String | Write-Output
Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object InterfaceAlias,IPAddress,PrefixLength | Format-Table -AutoSize | Out-String | Write-Output

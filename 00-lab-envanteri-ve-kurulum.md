# CRTeamer Lab — Ortam Kurulumu ve Envanter Raporu

| | |
|---|---|
| **Proje** | CRTeamer sertifika hazırlığı — Modül 0: Lab/AD kurulumu |
| **Analist** | ybserin (İTÜ Siber Güvenlik) |
| **Dönem** | 5–7 Aralık 2026 |
| **Ortam** | VirtualBox, izole NAT Network (`NAT1`), `10.0.2.0/24` |
| **Durum** | ✅ Modül 0 tamamlandı — sıradaki: Modül 1 (Local Enumeration & Reconnaissance) |
| **Kapsam** | Yalnızca yerel laboratuvar VM'leri (Kali, WinServer25, Win11-Client) |

> Bu doküman; laboratuvarın kurulum adımlarını, kullanılan komutları, alınan kararların gerekçelerini ve doğrulama kanıtlarını tek yerde toplar. Ekran görüntüleri `kali-output/crteamer-lab/` altında dağınık haldedir; ileride `portfolio/README.md` içindeki adlandırma kuralına göre normalize edilecektir.

---

## 1. Yönetici Özeti

İzole VirtualBox ortamında üç sanal makine ile küçük bir Active Directory labı kuruldu:

- **WinServer (10.0.2.4):** `lab.local` domain controller, DNS, SMB sunucusu.
- **Win11-Client (10.0.2.5):** Türkçe Windows 11 Pro, domain'e katılmış istemci, SRP kısıtı uygulanmış.
- **Kali (10.0.2.3):** Saldırgan/analiz makinesi; DNS kayıtları, port taraması ve SMB erişim testleri yapıldı.

Tamamlanan zenginleştirmeler: OU yapısı, Win11 domain client, SMB paylaşımı ve izin testleri, SPN'li servis hesabı (`svc_sql`, Kerberoasting altyapısı), Workstations OU ve **SRP GPO** (varsayılan Disallow + Windows/Program Files allowlist). Böylece Modül 1'den itibaren gerçekçi bir hedef yüzeyi hazır.

---

## 2. Lab Topolojisi

```
                    VirtualBox NAT Network — NAT1
                          10.0.2.0/24 (DHCP)
                                  │
             ┌────────────────────┼────────────────────┐
             │                    │                    │
       10.0.2.3            10.0.2.4             10.0.2.5
       Kali Linux          WinServer 2025       Win11-Client
       (analiz)            DC / DNS / SMB       domain client
                            lab.local            WIN11.lab.local
```

- Ağ tipi: **NAT Network** (Host-only değil), DHCP açık.
- Gateway: `10.0.2.1` (NAT Network gateway).
- DNS: Win11 ve WinServer için `10.0.2.4`. Kali'de `lab.local` ve `win11-client` `/etc/hosts` üzerinden çözülüyor.

---

## 3. Envanter

### 3.1 Sanal Makineler

| VM (VirtualBox adı) | İşletim Sistemi | Hostname | IP | MAC | Rol |
|---|---|---|---|---|---|
| Kali | Kali Linux | `kali` | `10.0.2.3` | `08:00:27:5A:87:BC` | Analiz / saldırgan |
| WinServer25 | Windows Server 2025 | `WIN-AHEKOF54CB1` | `10.0.2.4` | `08:00:27:54:07:FF` | DC, DNS, SMB |
| Win11-Client | Windows 11 Pro (TR x64) | `WIN11` | `10.0.2.5` | — | Domain client |

> Not: WinServer VM adı `WinServer25`; join sonrası bilgisayar adı `WIN-AHEKOF54CB1`. Karışmaması için dokümanda DC için `WIN-AHEKOF54CB1` kullanılmıştır.

### 3.2 Domain

| Alan | Değer |
|---|---|
| Domain | `lab.local` |
| NetBIOS | `LAB` |
| Forest / Domain Mode | `Windows2025Domain` |
| Domain SID | `S-1-5-21-513249649-3106246966-4068200812` |
| DC FQDN | `WIN-AHEKOF54CB1.lab.local` |
| Users Container | `CN=Users,DC=lab,DC=local` |
| Computers Container | `CN=Computers,DC=lab,DC=local` |

### 3.3 Kullanıcılar

| Kullanıcı | DN | Şifre | Durum | Not |
|---|---|---|---|---|
| Administrator | `CN=Administrator,CN=Users,DC=lab,DC=local` | `Password123!` | Enabled | Domain Admin; join testinde kullanıldı |
| Guest | `CN=Guest,CN=Users,DC=lab,DC=local` | — | Disabled | Varsayılan |
| krbtgt | `CN=krbtgt,CN=Users,DC=lab,DC=local` | — | Disabled | Varsayılan |
| test.user | `CN=test.user,OU=IT,DC=lab,DC=local` | `Password123!` | Enabled | SMB Change testi |
| sec.user | `CN=sec.user,OU=HR,DC=lab,DC=local` | `Password123!` | Enabled | SMB Read-only testi |
| svc_sql | `CN=svc_sql,OU=IT,DC=lab,DC=local` | `Summer2026!` | Enabled | SPN'li servis hesabı (Kerberoast hedefi) |

> Tüm lab hesaplarında `PasswordNeverExpires = True` bilinçli olarak kullanıldı (tekrarlanabilir lab). Şifreler yalnızca bu izole lab için geçerlidir.

### 3.4 OU Yapısı

```
DC=lab,DC=local
├── OU=Domain Controllers
│   └── CN=WIN-AHEKOF54CB1
├── OU=IT
│   ├── CN=test.user
│   └── CN=svc_sql
├── OU=HR
│   └── CN=sec.user
├── OU=Finance
├── OU=Workstations
│   └── CN=WIN11
└── CN=Users  (varsayılan konteyner)
    ├── CN=Administrator
    ├── CN=Guest
    └── CN=krbtgt
```

- **Neden OU?** GPO hedefleme, rol bazlı ayrım ve gerçekçi AD yapısı.
- **Not:** Ayrı bir `OU=Users` oluşturulamadı; `CN=Users` varsayılan konteyneri ile isim çakışması alındı (`name already in use`). Bu nedenle kullanıcılar önce `CN=Users` altında oluşturulup sonra IT/HR OU'larına taşındı.

### 3.5 SMB Paylaşımı

| Paylaşım | Yol | İzinler |
|---|---|---|
| `LabShare` | `C:\Shares\LabShare` | `lab.local\test.user` → Change; `lab.local\sec.user` → Read; `LAB\Administrator` → Full |

Doğrulama sonuçları:
- `test.user` → `put /tmp/smbtest.txt smbtest.txt` başarılı, `ls` içinde `smbtest.txt` göründü.
- `sec.user` → `put` denemesinde `NT_STATUS_ACCESS_DENIED`.

### 3.6 SPN / Servis Hesabı

| Alan | Değer |
|---|---|
| Hesap | `lab.local\svc_sql` |
| SPN | `MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433` |
| Şifre | `Summer2026!` |
| Amaç | Modül 7 (Kerberos-Based Attacks) için Kerberoasting altyapısı |

### 3.7 GPO / SRP

| Alan | Değer |
|---|---|
| GPO adı | `SRP-Workstations` |
| Link | `OU=Workstations,DC=lab,DC=local` |
| Varsayılan güvenlik düzeyi | **Disallowed** |
| Allowlist | 2 varsayılan registry-tabanlı yol (`%HKEY_LOCAL_MACHINE\SOFTWARE\...`), `%WINDIR%`, `%PROGRAMFILES%`, `C:\Program Files (x86)` → Unrestricted |
| Enforcement | “All software files except libraries (such as DLLs)” + **All users** |
| Doğrulama | `DefaultLevel=0`, `PolicyScope=0`, `TransparentEnabled=1`; `gpresult` → uygulanmış |

---

## 4. Yapılandırma Adımları ve Gerekçeleri

### 4.1 Ağ ve ICMP

**Yapılan:** WinServer'da `wf.msc` ile inbound custom rule: ICMPv4 Echo Request, Allow, tüm profiller, ad `ICMP-Allow-Ping`, remote IP yalnızca `10.0.2.3`.

**Neden:** Windows Server varsayılan olarak ICMP echo'ya cevap vermez; Kali→WinServer ping'i ilk denemede %100 loss oldu. Kural yalnızca Kali IP'sine kapsamlandırıldı; gereksiz yüzey açılmadı.

**Doğrulama:** `ping -c 4 10.0.2.4` → 4/4, %0 loss.

**Kanıtlar:**

![Kali — NAT Network NAT1](00-ortam-kurulumu/kali_vbox_network.png)
![WinServer — NAT Network NAT1](00-ortam-kurulumu/winserver_vbox_network.png)
![Kali IP — 10.0.2.3](00-ortam-kurulumu/kali_ip.png)
![WinServer IP — 10.0.2.4](00-ortam-kurulumu/winserver_ip.png)
![Win11 IP — 10.0.2.5](00-ortam-kurulumu/win11_client_ip.png)
![Kali→WinServer ping — 4/4](00-ortam-kurulumu/kali_ping.png)
![ICMP kuralı — Genel](00-ortam-kurulumu/winserver_icmp1.png)
![ICMP kuralı — Kapsam 10.0.2.3](00-ortam-kurulumu/winserver_icmp2.png)

### 4.2 WinServer Guest Additions

**Yapılan:** Devices → Insert Guest Additions CD Image → `amd64\VBoxWindowsAdditions-amd64.exe` → kurulum → reboot. `VBoxGuest` servisi Running; Shared Clipboard Bidirectional.

**Neden:** Host↔VM pano paylaşımı ve sürücü desteği; komut yapıştırma operasyonel hızı artırır.

### 4.3 Active Directory (`lab.local`)

**Yapılan:**
1. `Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools` → `Success`, `Restart Needed: No`, `Exit Code: NoChangeNeeded` (rol zaten kuruluydu).
2. DNS: `Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 10.0.2.4`; `ipconfig /flushdns`, `ipconfig /registerdns`.
3. `Install-ADDSForest -DomainName "lab.local" ...` birkaç kez `NewDomain was not recognized` hatası verdi (`Test.VerifyDcPromoCore.DCPromo.General.77`).
4. Server Manager'da "Promote this server..." açıldığında: *“Error determining whether the target server is already a domain controller; The target server is already a Domain Controller.”*
5. `Get-ADDomain` çalıştırıldı ve domainin zaten kurulu olduğu doğrulandı. **Kaldırma/sıfırlama yapılmadı.**

**Neden `lab.local`:** İzole lab ortamı; dış DNS bağımlılığı yok. Üretimde `.local` mDNS (RFC 6762) ile çakışabileceği için önerilmez; bu lab kapsamında kabul edilebilir bir tercih.

**Doğrulama değerleri:** `DistinguishedName: DC=lab,DC=local`, `DNSRoot: lab.local`, `NetBIOSName: LAB`, `DomainMode: Windows2025Domain`, `DomainSID: S-1-5-21-513249649-3106246966-4068200812`.

![AD DS rol kurulumu](02-active-directory-kurulumu/ad_ds_kurulumu.png)
![Get-ADDomain doğrulama](02-active-directory-kurulumu/dogrulama.png)

### 4.4 Kullanıcılar

**Yapılan:** `test.user` ve `sec.user` oluşturuldu; `Password123!`, `PasswordNeverExpires=True`, Enabled.

**Neden:** SMB izin farkı, domain join ve ilerleyen modüllerde kimlik bilgisi tekrar kullanımı (credential replay) için iki farklı yetkide hesap. Şifreler bilinçli olarak zayıf; lab tekrarlanabilirliği ve parola testleri için.

### 4.5 OU Yapısı ve Kullanıcı Taşıma

**Yapılan:** `IT`, `HR`, `Finance`, `Workstations` OU'ları oluşturuldu. `test.user` → IT, `sec.user` → HR, `svc_sql` → IT taşındı.

**Neden:** GPO'ları OU bazlı bağlamak, departman ayrımı ve gerçekçi AD hiyerarşisi. `Workstations` OU'su SRP GPO'sunun hedefi oldu.

**Not:** `OU=Users` oluşturma denemesi `CN=Users` ile çakıştığı için başarısız oldu; bu bir hata değil, AD'nin varsayılan konteyner davranışı.

![OU listesi ve kullanıcılar — taşıma öncesi](00-ortam-kurulumu/ad_rolleri_ve_out_yapisi.png)
![OU taşıma sonrası DN'ler](00-ortam-kurulumu/ou_users.png)

### 4.6 Win11 Domain Join

**Yapılan:**
1. Guest Additions kuruldu (pano sorunu çözüldü).
2. DNS: `Get-NetAdapter | Where-Object {$_.Status -eq 'Up'} | Set-DnsClientServerAddress -ServerAddresses 10.0.2.4` → `Get-DnsClientServerAddress` çıktısında Ethernet IPv4 `{10.0.2.4}`.
3. `Add-Computer -DomainName "lab.local" -Credential lab.local\Administrator -Restart -Force` ilk denemede `Kullanıcı adı veya parola hatalı` verdi.
4. WinServer'da `Net user Administrator Password123!` ile şifre sıfırlandı; komut tekrarlandı.
5. Reboot sonrası `Get-WmiObject -Class Win32_ComputerSystem | Select-Object Name, Domain` → `WIN11`, `lab.local`.

**Neden önce DNS:** Domain join, DC'yi DNS SRV kayıtlarıyla bulur. DNS `10.0.2.4` olmadan join başarısız olur.

![Domain join — kimlik bilgisi penceresi](00-ortam-kurulumu/add_user_win11.png)

### 4.7 Win11 ICMP Kuralı

**Yapılan:**
```powershell
New-NetFirewallRule -DisplayName "ICMP-Allow-Ping" -Direction Inbound -Protocol ICMPv4 -ICMPType 8 -Action Allow -RemoteAddress 10.0.2.3
```
**Neden:** Kali'den Win11'e erişim testi ve ileride lateral movement adımlarında temel bağlantı doğrulaması; kapsam yalnızca Kali IP'si.

### 4.8 Kali DNS ve Keşif

**Yapılan:** `/etc/hosts` dosyasına `10.0.2.4 lab.local` ve `10.0.2.5 win11-client` eklendi. `nmap -sn 10.0.2.0/24` ile canlı hostlar; `nmap -p 88,135,139,445,389,636 10.0.2.4` ile AD portları doğrulandı (hepsi OPEN).

**Neden:** İsim çözümleme ve servis keşfi; Modül 1/8 için başlangıç envanteri.

![Nmap — canlı host keşfi](00-ortam-kurulumu/nmap.png)
![Kali /etc/hosts kayıtları](00-ortam-kurulumu/win11_client_kali_etchosts_eklendi.png)

### 4.9 SMB Paylaşımı

**Yapılan:**
```powershell
New-Item -ItemType Directory -Path "C:\Shares\LabShare" -Force
New-SMBShare -Name "LabShare" -Path "C:\Shares\LabShare" -ChangeAccess "lab.local\test.user" -FullAccess "LAB\Administrator" -ReadAccess "LAB\sec.user"
```

**Neden:** Farklı erişim seviyeleri (Read/Change/Full) ile SMB numaralandırma ve izin testleri; Modül 1 ve 7 için hedef yüzey.

**Test dersi:** Kali'de `smbclient ... -U lab.local\test.user%Password123!` ilk denemede `NT_STATUS_LOGON_FAILURE` verdi. Nedeni bash'in `\t` dizisini kaçış olarak yorumlayıp tersbölüyü silmesiydi. Çözüm: kullanıcı adını tek tırnak içine almak:
```bash
smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "ls"
```

![WinServer — Administrator şifre sıfırlama ve SMB paylaşımı](00-ortam-kurulumu/winserver_smb_paylasimi.png)
![Get-SMBShare doğrulama](00-ortam-kurulumu/get_smbshare_ciktisi.png)
![Kali smbclient testleri](00-ortam-kurulumu/smbclient_ciktilari.png)

### 4.10 SPN'li Servis Hesabı

**Yapılan:**
```powershell
New-ADUser -Name "svc_sql" -SamAccountName svc_sql -UserPrincipalName svc_sql@lab.local `
  -AccountPassword (ConvertTo-SecureString -AsPlainText "Summer2026!" -Force) `
  -Enabled $true -PasswordNeverExpires $true -Description "SQL Service Account"

setspn -A MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433 lab.local\svc_sql
```
Doğrulama: `setspn -L lab.local\svc_sql` → `MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433`.

**Neden:** SPN'li kullanıcı hesapları, herhangi bir domain kullanıcısı tarafından TGS talebiyle Kerberoast edilebilir. `svc_sql`, Modül 7'deki Kerberos saldırıları için hazır hedef. Şifre mevsimsel desenli (`Summer2026!`) seçildi; ileride hedefli wordlist ile crack testi yapılacak.

![svc_sql oluşturma, setspn ve doğrulama](00-ortam-kurulumu/get_adduser.png)

### 4.11 Workstations OU ve Bilgisayar Taşıma

**Yapılan:** `OU=Workstations` oluşturuldu; `CN=WIN11` `CN=Computers` konteynerinden bu OU'ya taşındı. DC taşınmadı (Domain Controllers OU'sunda kalır).

**Neden:** SRP GPO'sunu yalnızca istemciye uygulamak; DC'yi kısıtlamamak.

![Workstations OU ve WIN11 taşıma](00-ortam-kurulumu/get_adcomputer.png)

### 4.12 SRP GPO (Software Restriction Policies)

**Neden AppLocker değil?** Win11 sürümü Pro. AppLocker resmi olarak Enterprise/Education sürümlerinde uygulanır; Pro'da SRP kullanılır. Syllabus “AppLocker/SRP” başlığını kapsar.

**Yapılan:**
```powershell
New-GPO -Name "SRP-Workstations" | New-GPLink -Target "OU=Workstations,DC=lab,DC=local" -LinkEnabled Yes
```
GUI (`gpmc.msc`) ile:
- `Software Restriction Policies` → yeni politika.
- **Security Levels:** `Disallowed` → *Set as Default*.
- **Additional Rules:** varsayılan gelen iki registry-tabanlı yol (`%HKEY_LOCAL_MACHINE\SOFTWARE\...` — SystemRoot/ProgramFilesDir karşılığı) + eklenen `%WINDIR%`, `%PROGRAMFILES%`, `C:\Program Files (x86)` → tümü *Unrestricted*.
- **Enforcement:** “All software files except libraries (such as DLLs)” + “All users”.

![SRP Security Levels — Disallowed Properties](00-ortam-kurulumu/group_policy.png)
![SRP Additional Rules — 5 allow kuralı](00-ortam-kurulumu/gpo_dir_izinler.png)

> Not: `group_policy.png` görüntüsü *Set as Default* öncesi alınmış (“Status: Not default level”). Nihai durum registry ile doğrulandı: `DefaultLevel=0`.

**Neden bu tasarım?** Varsayılan-deny + allowlist modeli; kullanıcı-yazılabilir dizinlerden (Desktop, Downloads, `C:\Temp`) çalıştırmayı engeller. “All users” seçimi sayesinde yerel admin ayrıcalığı politikayı atlayamaz. Bu, Modül 5 (LOLBin/bypass) ve Modül 13 (kısıtlı ortamda PowerShell) için gerçekçi bir kısıt sağlar.

**Doğrulama (Win11, Admin PowerShell):**
```powershell
gpupdate /force
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers" |
  Select-Object DefaultLevel, PolicyScope, TransparentEnabled
# DefaultLevel=0 (Disallowed), PolicyScope=0 (All users), TransparentEnabled=1

gpresult /r /scope:computer
# Applied GPOs: SRP-Workstations, Default Domain Policy
```

**Davranış testi:**
```powershell
New-Item -ItemType Directory -Path C:\Temp -Force
Copy-Item C:\Windows\System32\notepad.exe C:\Temp\np_test.exe
C:\Temp\np_test.exe   # engellendi (süreç başlamadı; PowerShell'den popup görünmeyebilir)
notepad.exe           # açıldı (allowlist yolu)
```

> Ek kanıt istenirse: Event Viewer → Windows Logs → Application içinde SRP engel kaydı (Event ID 865/866) veya Explorer'dan çalıştırmada “Bu program grup ilkesi tarafından engellendi” penceresi.

---

## 5. Komut Günlüğü

### 5.1 WinServer (Admin PowerShell)

```powershell
# --- Ağ ---
Get-NetAdapter
New-NetIPAddress -InterfaceAlias Ethernet -IPAddress 10.0.2.4 -PrefixLength 24 -DefaultGateway 10.0.2.1
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 10.0.2.4
Get-DnsClientServerAddress -InterfaceAlias Ethernet
ipconfig
ipconfig /flushdns
ipconfig /registerdns

# --- AD DS ---
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
Import-Module ADDSDeployment
Get-Command Install-ADDSForest
Install-ADDSForest -DomainName "lab.local" -SafeModeAdministratorPassword (ConvertTo-SecureString -AsPlainText "Password123!" -Force) -Force
Get-ADDomain

# --- Kullanıcılar ---
New-ADUser -Name "test.user" -SamAccountName test.user -UserPrincipalName test.user@lab.local -AccountPassword (ConvertTo-SecureString -AsPlainText "Password123!" -Force) -Enabled $true -PasswordNeverExpires $true
New-ADUser -Name "sec.user" -SamAccountName sec.user -UserPrincipalName sec.user@lab.local -AccountPassword (ConvertTo-SecureString -AsPlainText "Password123!" -Force) -Enabled $true -PasswordNeverExpires $true
Get-ADUser -Filter *

# --- Administrator şifre sıfırlama (join öncesi) ---
Net user Administrator Password123!

# --- OU'lar ---
New-ADOrganizationalUnit -Name "IT" -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "HR" -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Finance" -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Workstations" -Path "DC=lab,DC=local"
Get-ADOrganizationalUnit -Filter * | Select-Object Name, DistinguishedName

# --- Kullanıcı/bilgisayar taşıma ---
Move-ADObject -Identity "CN=test.user,CN=Users,DC=lab,DC=local" -TargetPath "OU=IT,DC=lab,DC=local"
Move-ADObject -Identity "CN=sec.user,CN=Users,DC=lab,DC=local" -TargetPath "OU=HR,DC=lab,DC=local"
Move-ADObject -Identity "CN=svc_sql,CN=Users,DC=lab,DC=local" -TargetPath "OU=IT,DC=lab,DC=local"
Move-ADObject -Identity "CN=WIN11,CN=Computers,DC=lab,DC=local" -TargetPath "OU=Workstations,DC=lab,DC=local"
Get-ADUser -Filter * -SearchBase "DC=lab,DC=local" | Select-Object Name, DistinguishedName
Get-ADComputer -Filter * -SearchBase "DC=lab,DC=local" | Select-Object Name, DistinguishedName

# --- SMB ---
New-Item -ItemType Directory -Path "C:\Shares\LabShare" -Force
New-SMBShare -Name "LabShare" -Path "C:\Shares\LabShare" -ChangeAccess "lab.local\test.user" -FullAccess "LAB\Administrator" -ReadAccess "LAB\sec.user"
Get-SMBShare | Where-Object {$_.Name -eq "LabShare"} | Select-Object Name, Path

# --- SPN'li servis hesabı ---
New-ADUser -Name "svc_sql" -SamAccountName svc_sql -UserPrincipalName svc_sql@lab.local -AccountPassword (ConvertTo-SecureString -AsPlainText "Summer2026!" -Force) -Enabled $true -PasswordNeverExpires $true -Description "SQL Service Account"
setspn -A MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433 lab.local\svc_sql
setspn -L lab.local\svc_sql
Get-ADUser svc_sql -Properties ServicePrincipalName | Select-Object Name, ServicePrincipalName

# --- GPO ---
New-GPO -Name "SRP-Workstations" | New-GPLink -Target "OU=Workstations,DC=lab,DC=local" -LinkEnabled Yes
Get-GPInheritance -Target "OU=Workstations,DC=lab,DC=local"
```

**GUI işlemleri (WinServer):**
- `wf.msc` → Inbound → Custom → ICMPv4 Echo Request → Allow → `ICMP-Allow-Ping` → remote `10.0.2.3`.
- `gpmc.msc` → `SRP-Workstations` → Edit → Security Settings → Software Restriction Policies → Disallowed (default) + 5 allow path rule (2'si varsayılan registry tabanlı + `%WINDIR%` + `%PROGRAMFILES%` + `C:\Program Files (x86)`) + Enforcement (All users).

### 5.2 Win11-Client (Admin PowerShell)

```powershell
# --- Adaptör ve DNS ---
Get-NetAdapter | Select-Object Name, InterfaceAlias, Status
Get-NetAdapter | Where-Object {$_.Status -eq 'Up'} | Set-DnsClientServerAddress -ServerAddresses 10.0.2.4
Get-DnsClientServerAddress

# --- Domain join ---
Add-Computer -DomainName "lab.local" -Credential lab.local\Administrator -Restart -Force
# reboot sonrası:
Get-WmiObject -Class Win32_ComputerSystem | Select-Object Name, Domain
# Name=WIN11, Domain=lab.local

# --- ICMP ---
New-NetFirewallRule -DisplayName "ICMP-Allow-Ping" -Direction Inbound -Protocol ICMPv4 -ICMPType 8 -Action Allow -RemoteAddress 10.0.2.3

# --- SRP doğrulama ---
gpupdate /force
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers" | Select-Object DefaultLevel, PolicyScope, TransparentEnabled
gpresult /r /scope:computer

# --- SRP davranış testi ---
New-Item -ItemType Directory -Path C:\Temp -Force
Copy-Item C:\Windows\System32\notepad.exe C:\Temp\np_test.exe
C:\Temp\np_test.exe
notepad.exe
```

### 5.3 Kali

```bash
# --- Ağ ve keşif ---
ip a
ping -c 4 10.0.2.4
nmap -sn 10.0.2.0/24
nmap -p 88,135,139,445,389,636 10.0.2.4
ping lab.local

# --- /etc/hosts ---
sudo nano /etc/hosts
# 10.0.2.4  lab.local
# 10.0.2.5  win11-client

ping -c 4 10.0.2.5
cat /etc/hosts

# --- SMB testleri ---
smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "ls"
echo "crteamer lab smb test" > /tmp/smbtest.txt
smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "put /tmp/smbtest.txt smbtest.txt; ls"
smbclient //10.0.2.4/LabShare -U 'lab.local\sec.user%Password123!' -c "put /tmp/smbtest.txt sectest.txt"

# --- Opsiyonel LDAP doğrulama (SPN görünürlüğü) ---
ldapsearch -x -H ldap://10.0.2.4 -D 'test.user@lab.local' -w 'Password123!' -b 'DC=lab,DC=local' '(servicePrincipalName=*)' sAMAccountName servicePrincipalName
```

---

## 6. Doğrulama Kanıtları (özet çıktılar)

- `Get-ADDomain`: `lab.local`, NetBIOS `LAB`, mode `Windows2025Domain`, SID `S-1-5-21-513249649-3106246966-4068200812`.
- `Get-ADUser`: test.user (IT), sec.user (HR), svc_sql (IT); Administrator/Guest/krbtgt `CN=Users`.
- `Get-ADComputer`: `WIN11` → `OU=Workstations`; `WIN-AHEKOF54CB1` → `OU=Domain Controllers`.
- SMB: test.user `put` başarılı; sec.user `NT_STATUS_ACCESS_DENIED`.
- SPN: `setspn -L` → `MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433`.
- SRP registry: `DefaultLevel=0`, `PolicyScope=0`, `TransparentEnabled=1`.
- `gpresult /r /scope:computer`: `SRP-Workstations`, `Default Domain Policy` uygulanmış.
- SRP davranışı: `C:\Temp\np_test.exe` başlamadı; `notepad.exe` açıldı.

---

## 7. Sorun Giderme Günlüğü

| # | Belirti | Kök neden | Çözüm |
|---|---|---|---|
| 1 | Kali→WinServer ping %100 loss | Windows ICMP'yi varsayılan engelliyor | `wf.msc` inbound ICMPv4 Echo Request, remote `10.0.2.3` |
| 2 | Win11/WinServer panosu çalışmıyor | Guest Additions yok | `VBoxWindowsAdditions-amd64.exe` kurulumu + reboot |
| 3 | `Install-ADDSForest`: “`NewDomain` was not recognized” | Domain zaten kuruluydu / promo önkoşul doğrulaması | `Get-ADDomain` ile doğrulama; kaldırma yapılmadı |
| 4 | `New-NetIPAddress`: “Instance already exists” | IP DHCP'den zaten atanmış | IP korunarak DNS ayarına geçildi |
| 5 | `Get-DnsClientServerAddress -InterfaceAlias "Ethernet"` ambiguous | Adaptör adı/eşleşme sorunu | `Get-NetAdapter` pipeline'ı ile DNS ayarı; parametresiz doğrulama |
| 6 | `Add-Computer`: “Kullanıcı adı veya parola hatalı” | Administrator şifresi net değildi | WinServer'da `Net user Administrator Password123!`; tekrar join |
| 7 | `smbclient`: `NT_STATUS_LOGON_FAILURE` | Bash tersbölüyü yuttu (`lab.localtest.user`) | Kullanıcı adını tek tırnak içine al |
| 8 | SRP testinde popup görünmedi | PowerShell'den başlatmada blok sessiz; süreç başlamadı | Davranış doğru; kanıt olarak Event Viewer 865/866 kullanılabilir |
| 9 | Win11 Home mu Pro mu belirsizliği | — | Domain join başarılı olduğu için Pro olduğu doğrulandı (Home domain'e katılamaz) |

---

## 8. Ekran Görüntüsü Envanteri

> 22 PNG görsel tek tek açılıp içerikleri doğrulandı (7 Aralık 2026). Bazı dosya adları içerikle birebir örtüşmüyor; “İçerik” kolonu gerçek ekranı, “Önerilen ad” kolonu ileride yapılacak yeniden adlandırmayı gösterir. Nihai kural: `YYYYMMDD_HHMM_aciklama.png`.

| Adım | Mevcut dosya | İçerik (doğrulandı) | Önerilen ad |
|---|---|---|---|
| VM ağ ayarı (Kali) | `00-ortam-kurulumu/kali_vbox_network.png` | NAT Network `NAT1`, MAC `08:00:27:5A:87:BC` | `..._kali-nat-network.png` |
| VM ağ ayarı (WinServer) | `00-ortam-kurulumu/winserver_vbox_network.png` | NAT Network `NAT1`, MAC `08:00:27:54:07:FF` | `..._winserver-nat-network.png` |
| Kali IP | `00-ortam-kurulumu/kali_ip.png` | `eth0` → `10.0.2.3/24` | `..._kali-ip.png` |
| WinServer IP | `00-ortam-kurulumu/winserver_ip.png` | `ipconfig` → `10.0.2.4`, GW `10.0.2.1` | `..._winserver-ip.png` |
| Win11 IP | `00-ortam-kurulumu/win11_client_ip.png` | `ipconfig` → `10.0.2.5`, GW `10.0.2.1` | `..._win11-ip.png` |
| Ping | `00-ortam-kurulumu/kali_ping.png` | 4/4, %0 loss | `..._ping-basarili.png` |
| ICMP kuralı | `00-ortam-kurulumu/winserver_icmp1.png`, `winserver_icmp2.png` | Allow + Scope `10.0.2.3` | `..._icmp-kurali.png` |
| Nmap | `00-ortam-kurulumu/nmap.png` | `-sn` → 4 host (`.1`, `.2`, `.3`, `.4`) | `..._nmap-host-kesfi.png` |
| Kali `/etc/hosts` | `00-ortam-kurulumu/win11_client_kali_etchosts_eklendi.png` | `10.0.2.4 lab.local`, `10.0.2.5 win11-client` | `..._etc-hosts.png` |
| AD DS rolü | `02-active-directory-kurulumu/ad_ds_kurulumu.png` | `Install-WindowsFeature` → Success | `..._adds-rol-kurulumu.png` |
| AD doğrulama | `02-active-directory-kurulumu/dogrulama.png` | `Get-ADDomain` çıktısı | `..._get-addomain.png` |
| OU + kullanıcılar (taşıma öncesi) | `00-ortam-kurulumu/ad_rolleri_ve_out_yapisi.png` | IT/HR/Finance OU; test/sec `CN=Users` | `..._ou-listesi.png` |
| OU taşıma | `00-ortam-kurulumu/ou_users.png` | `Move-ADObject` + son DN'ler (IT/HR) | `..._ou-tasima.png` |
| Domain join kimlik penceresi | `00-ortam-kurulumu/add_user_win11.png` | `lab.local\Administrator` credential prompt | `..._domain-join-credential.png` |
| Workstations OU + WIN11 | `00-ortam-kurulumu/get_adcomputer.png` | `WIN11` → `OU=Workstations` | `..._workstations-ou.png` |
| SMB share + şifre sıfırlama | `00-ortam-kurulumu/winserver_smb_paylasimi.png` | `Net user ...`, `New-SMBShare`, `Get-SMBShare` (şifre komutta görünür) | `..._smb-paylasimi.png` |
| `Get-SMBShare` | `00-ortam-kurulumu/get_smbshare_ciktisi.png` | `LabShare` → `C:\Shares\LabShare` | `..._get-smbshare.png` |
| `smbclient` testleri | `00-ortam-kurulumu/smbclient_ciktilari.png` | test.user `put` OK; sec.user `ACCESS_DENIED` | `..._smbclient-testleri.png` |
| SPN doğrulama | `00-ortam-kurulumu/get_adduser.png` | `svc_sql` + `setspn` + `Get-ADUser` (SPN görünür) | `..._setspn-svc-sql.png` |
| SRP Security Levels | `00-ortam-kurulumu/group_policy.png` | Disallowed Properties; *Set as Default* öncesi (“Not default level”) | `..._srp-disallowed.png` |
| SRP Additional Rules | `00-ortam-kurulumu/gpo_dir_izinler.png` | 5 allow kuralı (2'si varsayılan registry + `%WINDIR%` + `%PROGRAMFILES%` + `C:\Program Files (x86)`) | `..._srp-allow-rules.png` |

**Eksik / alınacak görseller:**

| Kanıt | Önerilen dosya |
|---|---|
| Security Levels *Set as Default* sonrası (Disallowed `(Default)`) | `srp_security_levels_default.png` |
| Enforcement sekmesi (All users) | `srp_enforcement.png` |
| Win11 `gpresult` → `SRP-Workstations` | `win11_gpresult_srp.png` |
| Win11 `C:\Temp\np_test.exe` blok testi | `srp_block_test.png` |
| Domain join sonrası `Name/Domain` doğrulaması | `domain_join_dogrulama.png` |
| Snapshot ekranı | `snapshots.png` |
| (Opsiyonel) Event Viewer SRP kaydı 865/866 | `event_viewer_srp.png` |

**Yeniden adlandırma notları:**
- `get_adduser.png` adı yanıltıcı: içerik SPN kanıtı (`svc_sql`).
- `ou_users.png` adı yanıltıcı: içerik OU taşıma kanıtı.
- `winserver_smb_paylasimi.png` ve `get_adduser.png` görsellerinde parolalar komut satırında görünüyor; portföy yayınında maskeleme düşünülebilir.
- `add_user_win11.png` adı “kullanıcı ekleme” gibi dursa da içerik domain join kimlik penceresi.

Ek dosya: `00-ortam-kurulumu/kurulum_komutlari_kali&winserver.docx` (komut derlemesi; ileride `assets/configs/` veya bu dokümanla birleştirilebilir).

---

## 9. Snapshot Planı

- `pre-SRP-baseline` — SRP testi öncesi (alındıysa).
- `SRP-active` — SRP doğrulandıktan sonra (Win11 + WinServer).
- `lab-ready` — Kali tarafı `/etc/hosts` + SMB testleri sonrası.

Notlar:
- VirtualBox'ta VM **çalışırken** snapshot alınabilir: Machine → Take Snapshot. Anlık snapshot disk durumunu kaydeder; RAM dahil değildir, restore'da makine yeniden boot eder.
- Restore öncesi VM'in kapalı olması gerekir.
- En temiz baseline için VM'i düzgün kapatıp (`shutdown /s /t 0`) sonra snapshot almak tercih edilir.

---

## 10. Sonraki Adımlar

1. **Modül 1 — Local Enumeration & Reconnaissance**
   - Win11 üzerinde kullanıcı/grup/oturum/privilege keşfi (`whoami /all`, `systeminfo`, `net user`, `net localgroup`, `Get-LocalUser`, servisler, görevler).
   - Kali'den ağ/servis keşfi (nmap servis taraması, SMB/LDAP enumeration).
   - SRP varlığının keşfi: `Get-ItemProperty HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers`.
2. **Modül 5/12** için SRP bypass senaryoları (LOLBin, imzalı binary, script host).
3. **Modül 7** için `svc_sql` üzerinden Kerberoasting + hedefli wordlist crack testi.
4. Portföy düzeni: ekran görüntülerini README kuralına göre yeniden adlandırma, eksik kanıtları tamamlama.

---

## 11. Karar Gerekçeleri — Özet Tablo

| Karar | Gerekçe |
|---|---|
| `lab.local` | İzole lab; dış DNS bağımlılığı yok. Üretimde `.local` önerilmez. |
| DHCP IP'ler | NAT Network DHCP; sabit IP ihtiyacı yok, envanterde kayıtlı. |
| `PasswordNeverExpires` | Lab tekrarlanabilirliği; parolalar envanterde. |
| Zayıf/mevsimsel parolalar | SMB ve Kerberoast testleri için bilinçli. |
| SRP (AppLocker değil) | Win11 Pro'da AppLocker uygulanmaz; SRP tüm sürümlerde çalışır. |
| SRP default Disallowed | Allowlist modeli; kullanıcı-yazılabilir dizinlerden çalıştırmayı engeller. |
| SRP “All users” | Yerel admin ayrıcalığı politikayı atlayamasın. |
| `Workstations` OU | GPO'yu yalnızca istemciye uygulamak; DC'yi etkilememek. |
| SPN'li `svc_sql` | Kerberoasting için gerçekçi hedef; Modül 7 altyapısı. |

---

## 12. Syllabus Kapsam Analizi (Modül 0 sonrası)

**Durum göstergesi:** ✅ tam kapsam · 🟡 kısmi (ek vector/tooling gerekli) · ❌ kapsam dışı (lab’da yok)

| # | Syllabus | Durum | Mevcut labda ne var? | Eksik / öneri |
|---|---|---|---|---|
| 1 | Red Team Infrastructure & OPSEC | ❌ | Kali saldırgan makinesi | C2 (Sliver/Havoc), Nginx redirector, staging, profil, OPSEC checklist |
| 2 | Payload Development & Execution | 🟡 | PowerShell/.NET/LOLBins çalışabilir; SRP var | Sliver/Donut/shellcode runner, injection, Defender testi |
| 3 | Initial Access Techniques | ❌ | Senaryo assumed breach başlıyor | LabShare üzerinden LNK/ISO/HTA phishing simülasyonu; password spray |
| 4 | Local Enumeration & Reconnaissance | ✅ | `test.user` + Win11 + Kali | Pratik ve raporlama |
| 5 | Windows Privilege Escalation | 🟡 | Standart kullanıcı, SRP | Kasıtlı zayıf servis/görev, unquoted path, SeImpersonate vector’ü |
| 6 | Credential Access & Replay | 🟡 | Admin sonrası SAM/LSASS mümkün; SMB creds | Win11’de admin oturumu/cached cred, DPAPI/LSASS pratiği |
| 7 | Lateral Movement | 🟡 | Win11 → DC erişimi var; WinRM kapalı | WinRM aç, SMB/WMI/PsExec/WinRM pratiği |
| 8 | Active Directory Enumeration | ✅ | LDAP/Kerberos, OU/users/GPO/SPN | BloodHound/PowerView pratiği |
| 9 | Kerberos-Based Attacks | 🟡 | Kerberoast için `svc_sql` hazır | AS-REP roastable kullanıcı; RBCD/constrained delegation |
| 10 | Domain Privilege Escalation | ❌ | DA’ya organik teknik yol yok | `svc_sql`’e DCSync hakkı veya ACL zinciri ekle |
| 11 | Active Directory Persistence | 🟡 | DA sonrası uygulanabilir; henüz DA yolu yok | Golden/AdminSDHolder/SID History/DCShadow pratiği |
| 12 | Living-off-the-Land & Native Binary Abuse | ✅ | SRP + System32 binary’leri | certutil/mshta/regsvr32/installutil/msbuild pratiği |
| 13 | PowerShell & .NET Tradecraft | 🟡 | PowerShell/.NET var; SRP/Defender | CLM/JEA testi, AMSI/ETW, in-memory .NET |
| 14 | Offensive .NET & Tool Modification | 🟡 | .NET Framework + `csc.exe` | .NET SDK, Rubeus/Seatbelt modifikasyonu, Donut |
| 15 | Privilege Maintenance & Access Expansion | 🟡 | DA sonrası persistence mümkün | RBCD/delegation; opsiyonel trust; ACL envanteri |

**Özet:** 3 tam (4, 8, 12), 9 kısmi, 3 kapsam dışı (1, 3, 10).

**Öncelikli aksiyonlar:**
- **P0 — DA yolu:** `svc_sql` hesabına DCSync hakkı (`DS-Replication-Get-Changes`, `Get-Changes-All`) veya `test.user → ACL → svc_sql → DCSync` zinciri ekle. Bu olmadan senaryo teknikle DA’ya ulaşamaz; bilinen Administrator parolası senaryo dışıdır.
- **P0 — Windows privesc:** Win11’de zayıf ACL’li bir servis veya SYSTEM çalışan zayıf izinli scheduled task ekle.
- **P1:** AS-REP roastable kullanıcı (`svc_legacy`), WinRM enable, Win11’de admin oturumu/cached cred, Sliver C2 + LNK/ISO initial access simülasyonu.
- **P2:** CLM/JEA testi, RBCD/delegation, opsiyonel ADCS/trust.
- **Dokümantasyon:** Eklenen her vector için önce/sonra kanıtı ve snapshot notu.

---

*Son güncelleme: 7 Aralık 2026 — Modül 0 kapanışı + kapsam analizi.*

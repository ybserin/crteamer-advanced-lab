# Lab envanteri ve ilk kurulum

Bu not Aralık 2026'daki ilk kurulumu anlatıyor. O sırada DC, Win11 istemcisi, Kali, domain, SMB paylaşımı, SPN'li servis hesabı ve SRP GPO'su kuruldu. Sonraki aşamaları ve advanced tarafı `04-advanced-lab-kurulumu.md` dosyasında.

Ekran görüntüleri `00-ortam-kurulumu/` ve `02-active-directory-kurulumu/` altında.

## Ortam

VirtualBox üzerinde üç VM var. Hepsi `NAT1` NAT Network'ünde, `10.0.2.0/24` ağında.

| VM | İşletim sistemi | Hostname | IP | MAC |
|---|---|---|---|---|
| Kali | Kali Linux | `kali` | `10.0.2.3` | `08:00:27:5A:87:BC` |
| WinServer25 | Windows Server 2025 | `WIN-AHEKOF54CB1` | `10.0.2.4` | `08:00:27:54:07:FF` |
| Win11-Client | Windows 11 Pro TR x64 | `WIN11` | `10.0.2.5` | değişken |

Gateway `10.0.2.1`. WinServer ve Win11 DNS olarak `10.0.2.4` kullanıyor. Kali'de `lab.local` ve `win11-client` `/etc/hosts` içinden çözülüyor.

VirtualBox'taki VM adı `WinServer25`, bilgisayar adı join sonrası `WIN-AHEKOF54CB1`. Dokümanda DC için bilgisayar adını kullanıyorum.

Domain bilgileri:

- Domain `lab.local`, NetBIOS `LAB`.
- Domain modu `Windows2025Domain`.
- Domain SID `S-1-5-21-513249649-3106246966-4068200812`.
- DC FQDN `WIN-AHEKOF54CB1.lab.local`.
- Kullanıcılar için `CN=Users,DC=lab,DC=local`, bilgisayarlar için `CN=Computers,DC=lab,DC=local`.

## Hesaplar

| Kullanıcı | DN | Parola | Not |
|---|---|---|---|
| Administrator | `CN=Administrator,CN=Users,DC=lab,DC=local` | `Password123!` | Domain Admin |
| Guest | `CN=Guest,CN=Users,DC=lab,DC=local` | yok | Kapalı, varsayılan |
| krbtgt | `CN=krbtgt,CN=Users,DC=lab,DC=local` | yok | Kapalı, varsayılan |
| test.user | `CN=test.user,OU=IT,DC=lab,DC=local` | `Password123!` | SMB Change testi |
| sec.user | `CN=sec.user,OU=HR,DC=lab,DC=local` | `Password123!` | SMB Read testi |
| svc_sql | `CN=svc_sql,OU=IT,DC=lab,DC=local` | `Summer2026!` | SPN'li servis hesabı, Kerberoast hedefi |

Hesaplarda `PasswordNeverExpires = True`. Parolalar tekrarlanabilir lab için bilerek sade.

OU yapısı:

```text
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
└── CN=Users
    ├── CN=Administrator
    ├── CN=Guest
    └── CN=krbtgt
```

GPO hedeflemek ve departman ayrımı yapmak için OU kullandım. `OU=Users` açmayı denedim, `CN=Users` ile isim çakıştı. Kullanıcıları önce `CN=Users` altında oluşturup sonra IT ve HR OU'larına taşıdım. Bu AD'nin normal davranışı.

## Paylaşımlar, SPN ve GPO

LabShare:

| Paylaşım | Yol | İzinler |
|---|---|---|
| `LabShare` | `C:\Shares\LabShare` | `LAB\test.user` Change, `LAB\sec.user` Read, `LAB\Administrator` Full |

`test.user` ile dosya yükledim ve listede gördüm. `sec.user` ile yükleme denemesi `NT_STATUS_ACCESS_DENIED` döndü.

`svc_sql` hesabında `MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433` SPN'si var. Parola `Summer2026!`. Kerberoast için hazır hedef. İleride hedefli kelime listesiyle crack denemesi yapılacak.

SRP GPO'su:

- Ad `SRP-Workstations`, `OU=Workstations,DC=lab,DC=local` altına bağlı.
- Varsayılan güvenlik düzeyi Disallowed.
- Allowlist'te iki varsayılan registry yolu, `%WINDIR%`, `%PROGRAMFILES%` ve `C:\Program Files (x86)` var.
- Enforcement açık. Kapsam "All software files except libraries" ve "All users".
- Registry doğrulaması: `DefaultLevel=0`, `PolicyScope=0`, `TransparentEnabled=1`.
- `gpresult` çıktısında GPO uygulanmış görünüyor.

Win11 Pro'da AppLocker yok. AppLocker Enterprise ve Education sürümlerinde çalışıyor, bu yüzden SRP kullandım.

## Kurulum adımları

### Ağ ve ping

WinServer'da `wf.msc` üzerinden inbound kural ekledim: ICMPv4 Echo Request, Allow, tüm profiller, ad `ICMP-Allow-Ping`, kaynak sadece `10.0.2.3`.

Windows Server varsayılan olarak ping'e cevap vermiyordu; Kali'den ilk deneme %100 loss oldu. Kuralı sadece Kali IP'sine açtım. Sonra `ping -c 4 10.0.2.4` dört pakete de cevap verdi.

Ekran görüntüleri:

- `00-ortam-kurulumu/kali_vbox_network.png`
- `00-ortam-kurulumu/winserver_vbox_network.png`
- `00-ortam-kurulumu/kali_ip.png`
- `00-ortam-kurulumu/winserver_ip.png`
- `00-ortam-kurulumu/win11_client_ip.png`
- `00-ortam-kurulumu/kali_ping.png`
- `00-ortam-kurulumu/winserver_icmp1.png`
- `00-ortam-kurulumu/winserver_icmp2.png`

### Guest Additions

WinServer ve Win11'de Devices menüsünden Guest Additions CD'sini takıp `amd64\VBoxWindowsAdditions-amd64.exe` ile kurdum, sonra reboot ettim. `VBoxGuest` servisi çalışıyor, clipboard iki yönlü. Kurulumdan önce pano paylaşımı çalışmıyordu.

### Active Directory

WinServer'da:

```powershell
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
Set-DnsClientServerAddress -InterfaceAlias Ethernet -ServerAddresses 10.0.2.4
ipconfig /flushdns
ipconfig /registerdns
Install-ADDSForest -DomainName "lab.local" -SafeModeAdministratorPassword (ConvertTo-SecureString -AsPlainText "Password123!" -Force) -Force
```

`Install-ADDSForest` birkaç kez `NewDomain was not recognized` hatası verdi. Server Manager'ı açınca "target server is already a Domain Controller" mesajı geldi. `Get-ADDomain` ile baktım, domain zaten kuruluydu. Sıfırlama veya kaldırma yapmadım.

Domain adı olarak `lab.local` kullandım. Dış DNS bağımlılığı olmasın ve tamamen izole çalışsın diye. Üretim ortamında `.local` mDNS ile çakışabileceği için önerilmiyor, bu labda sorun değil.

Doğrulama: `DistinguishedName: DC=lab,DC=local`, `DNSRoot: lab.local`, `NetBIOSName: LAB`, `DomainMode: Windows2025Domain`, `DomainSID: S-1-5-21-513249649-3106246966-4068200812`.

Ekran görüntüleri:

- `02-active-directory-kurulumu/ad_ds_kurulumu.png`
- `02-active-directory-kurulumu/dogrulama.png`

### Kullanıcılar ve OU'lar

`test.user` ve `sec.user` hesaplarını `Password123!` parolasıyla, `PasswordNeverExpires=True` ve Enabled olarak açtım. Birini SMB Change diğerini Read testinde kullanıyorum. İleride credential replay ve domain join için iki ayrı kullanıcı gerekiyordu.

`IT`, `HR`, `Finance` ve `Workstations` OU'larını açtım. `test.user` ve `svc_sql` IT'ye, `sec.user` HR'ye gitti. `Workstations` OU'su SRP GPO'sunun hedefi.

Ekran görüntüleri:

- `00-ortam-kurulumu/ad_rolleri_ve_out_yapisi.png`
- `00-ortam-kurulumu/ou_users.png`

### Win11 domain join

Win11'de DNS'i `10.0.2.4` yaptım. İlk `Add-Computer` denemesi "Kullanıcı adı veya parola hatalı" verdi. WinServer'da Administrator parolasını `net user Administrator Password123!` ile sıfırlayınca tekrar deneme geçti.

```powershell
Add-Computer -DomainName "lab.local" -Credential lab.local\Administrator -Restart -Force
```

Reboot sonrası `Get-WmiObject -Class Win32_ComputerSystem` çıktısı `WIN11` ve `lab.local` geldi. Domain join DC'yi DNS SRV kayıtlarıyla bulduğu için DNS'i önce ayarlamak gerekiyor.

Win11'de de Kali IP'sine ICMP kuralı ekledim:

```powershell
New-NetFirewallRule -DisplayName "ICMP-Allow-Ping" -Direction Inbound -Protocol ICMPv4 -ICMPType 8 -Action Allow -RemoteAddress 10.0.2.3
```

Ekran görüntüsü: `00-ortam-kurulumu/add_user_win11.png`.

### Kali DNS ve keşif

Kali'de `/etc/hosts` dosyasına `10.0.2.4 lab.local` ve `10.0.2.5 win11-client` ekledim. `nmap -sn 10.0.2.0/24` ile hostları gördüm. DC üzerinde `nmap -p 88,135,139,445,389,636 10.0.2.4` çalıştırdım, hepsi açık döndü.

Ekran görüntüleri:

- `00-ortam-kurulumu/nmap.png`
- `00-ortam-kurulumu/win11_client_kali_etchosts_eklendi.png`

### SMB paylaşımı

WinServer'da:

```powershell
New-Item -ItemType Directory -Path "C:\Shares\LabShare" -Force
New-SMBShare -Name "LabShare" -Path "C:\Shares\LabShare" -ChangeAccess "lab.local\test.user" -FullAccess "LAB\Administrator" -ReadAccess "LAB\sec.user"
```

Kali'de `smbclient` ilk denemede `NT_STATUS_LOGON_FAILURE` verdi. Sebep bash'in `\t` dizisini kaçış olarak yorumlamasıydı. Kullanıcı adını tek tırnak içine alınca düzeldi:

```bash
smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "ls"
```

Ekran görüntüleri:

- `00-ortam-kurulumu/winserver_smb_paylasimi.png`
- `00-ortam-kurulumu/get_smbshare_ciktisi.png`
- `00-ortam-kurulumu/smbclient_ciktilari.png`

### Servis hesabı

```powershell
New-ADUser -Name "svc_sql" -SamAccountName svc_sql -UserPrincipalName svc_sql@lab.local `
  -AccountPassword (ConvertTo-SecureString -AsPlainText "Summer2026!" -Force) `
  -Enabled $true -PasswordNeverExpires $true -Description "SQL Service Account"

setspn -A MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433 lab.local\svc_sql
```

`setspn -L lab.local\svc_sql` SPN'yi gösterdi. Herhangi bir domain kullanıcısı bu SPN için TGS isteyebiliyor, yani Kerberoast hedefi.

Ekran görüntüsü: `00-ortam-kurulumu/get_adduser.png`.

### Workstations OU ve SRP

`OU=Workstations` açtım, `CN=WIN11` bilgisayarını `CN=Computers` altından buraya taşıdım. DC `Domain Controllers` OU'sunda kaldı. SRP sadece istemciye uygulanıyor.

```powershell
New-GPO -Name "SRP-Workstations" | New-GPLink -Target "OU=Workstations,DC=lab,DC=local" -LinkEnabled Yes
```

GPMC ile politikayı düzenledim. Security Levels bölümünde Disallowed seçip default yaptım. Additional Rules altına iki varsayılan registry yolunu, `%WINDIR%`, `%PROGRAMFILES%` ve `C:\Program Files (x86)` yollarını Unrestricted olarak ekledim. Enforcement kısmında "All software files except libraries" ve "All users" seçili.

Bu tasarım varsayılan olarak engelliyor, sadece allowlist'e izin veriyor. Desktop, Downloads ve `C:\Temp` gibi kullanıcı dizinlerinden çalıştırma engelleniyor. "All users" seçili olduğu için yerel admin de politikayı atlayamıyor. LOLBin ve kısıtlı ortam pratiği için gerçekçi bir engel.

`group_policy.png` ekran görüntüsü Set as Default öncesi alınmış, orada "Status: Not default level" yazıyor. Son durumu registry ile doğruladım: `DefaultLevel=0`.

Doğrulama komutları:

```powershell
gpupdate /force
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers" |
  Select-Object DefaultLevel, PolicyScope, TransparentEnabled
gpresult /r /scope:computer

New-Item -ItemType Directory -Path C:\Temp -Force
Copy-Item C:\Windows\System32\notepad.exe C:\Temp\np_test.exe
C:\Temp\np_test.exe
notepad.exe
```

`C:\Temp\np_test.exe` başlamadı. `notepad.exe` açıldı. Olay kaydı için Event Viewer altında Application logunda 865 veya 866 numaralı SRP engel kaydı görülebilir.

Ekran görüntüleri:

- `00-ortam-kurulumu/group_policy.png`
- `00-ortam-kurulumu/gpo_dir_izinler.png`

### Kali'den doğrulama

```bash
ip a
ping -c 4 10.0.2.4
nmap -sn 10.0.2.0/24
nmap -p 88,135,139,445,389,636 10.0.2.4

smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "ls"
echo "crteamer lab smb test" > /tmp/smbtest.txt
smbclient //10.0.2.4/LabShare -U 'lab.local\test.user%Password123!' -c "put /tmp/smbtest.txt smbtest.txt; ls"
smbclient //10.0.2.4/LabShare -U 'lab.local\sec.user%Password123!' -c "put /tmp/smbtest.txt sectest.txt"
```

LDAP doğrulaması da denedim:

```bash
ldapsearch -x -H ldap://10.0.2.4 -D 'test.user@lab.local' -w 'Password123!' -b 'DC=lab,DC=local' '(servicePrincipalName=*)' sAMAccountName servicePrincipalName
```

## Sorun ve çözümler

| Sorun | Sebep | Çözüm |
|---|---|---|
| Kali'den WinServer ping %100 loss | Windows ICMP'ye varsayılan cevap vermiyor | `wf.msc` ile inbound ICMPv4 Echo, kaynak `10.0.2.3` |
| Win11 ve WinServer panosu çalışmıyor | Guest Additions yok | `VBoxWindowsAdditions-amd64.exe` kurulumu ve reboot |
| `Install-ADDSForest` hata veriyor | Domain zaten kuruluydu | `Get-ADDomain` ile doğrulama, kaldırma yapılmadı |
| Win11 domain join "kullanıcı adı veya parola hatalı" | Administrator parolası beklenen değerde değildi | `net user Administrator Password123!` |
| `smbclient` logon failure | bash `\t` dizisini kaçış saydı | Kullanıcı adını tek tırnak içine al |
| `OU=Users` oluşturulamıyor | `CN=Users` ile isim çakışması | Varsayılan `CN=Users` kullanıldı |

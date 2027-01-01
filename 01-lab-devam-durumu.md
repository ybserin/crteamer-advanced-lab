# 7 Aralık 2026 ara durumu

Bu not labın Aralık ayındaki ara halini tutuyor. O gün temel lab kurulmuştu, advanced kısım henüz yoktu. 1 Ocak'ta advanced tarafı bitirdim; son durum için `04-advanced-lab-kurulumu.md` dosyasına bak.

## O günkü durum

- VirtualBox'ta `NAT1` ağı ve üç VM vardı: Kali `10.0.2.3`, DC `10.0.2.4`, Win11 `10.0.2.5`.
- Domain `lab.local` çalışıyordu. DC adı `WIN-AHEKOF54CB1`.
- Win11 domain'e katılmıştı, SRP GPO'su uygulanıyordu.
- Temel kullanıcılar, OU'lar, LabShare, SPN'li `svc_sql` ve SRP tamamdı.
- Faz 1'de `svc_sql` hesabına DCSync hakları verilmiş, Win11'de `VulnSvc` servisi kurulmuştu.
- Faz 2'de `svc_legacy` AS-REP için hazırlanmış, DC'de WinRM açılmış, Win11'de Administrator oturumu bırakılmış, `test.user → helpdesk → svc_sql` ACL zinciri kurulmuştu.
- `helpdesk` parolası o gün belirsizdi. `Helpdesk2026!` parola politikasına takılmıştı. Sonrasında `Str0ng!Pass2026` ile düzeltildi.
- C2, initial access, ADCS, delegation, RBCD ve JEA henüz yoktu. Bunlar 1 Ocak'ta eklendi.

O gün labı duraklatıp harici lablarla çalışmaya geçmiştik. Planlar `02-lab-arastirma-ve-calisma-plani.md` ve `03-ucretsiz-ogrenci-plani.md` dosyalarında.

## VM'ler

| VM | Hostname | IP | Rol |
|---|---|---|---|
| Kali | `kali` | `10.0.2.3` | Saldırgan, analiz |
| WinServer25 | `WIN-AHEKOF54CB1` | `10.0.2.4` | DC, DNS, SMB, WinRM |
| Win11 | `WIN11` | `10.0.2.5` | Domain istemcisi, SRP |

## O günkü hesaplar

| Kullanıcı | OU | Parola | Not |
|---|---|---|---|
| Administrator | `CN=Users` | `Password123!` | Domain Admin |
| test.user | `OU=IT` | `Password123!` | Standart kullanıcı, foothold |
| sec.user | `OU=HR` | `Password123!` | SMB Read testi |
| svc_sql | `OU=IT` | `Summer2026!` | SPN'li, DCSync hakkı var |
| svc_legacy | `OU=IT` | `Legacy2026!` | AS-REP roastable |
| helpdesk | `OU=IT` | sonradan `Str0ng!Pass2026` | ACL zinciri hesabı |

Guest ve krbtgt varsayılan, disabled hesaplar.

## O günkü saldırı yüzeyi

- `svc_sql` DCSync: Kerberoast sonrası DCSync ile DA.
- `VulnSvc`: Win11'de `C:\ProgramData\VulnSvc\svc.exe`. `test.user` binary'yi değiştirebiliyor, servis SYSTEM.
- `svc_legacy`: AS-REP roasting hedefi.
- `helpdesk` ACL zinciri: `test.user` GenericAll ile helpdesk parolasını sıfırlıyor, helpdesk da `svc_sql` parolasını.
- DC WinRM 5985: lateral hareket için açık. Sonradan Kali'ye kapatıldı, Win11 üzerinden gidiliyor.
- Win11'de Administrator oturumu: LSASS'te domain admin credential'ı kalıyor.

## Tamamlananlar

Temel lab:

- AD `lab.local`, DNS, IT/HR/Finance/Workstations OU'ları, kullanıcılar.
- LabShare ve izin testleri: test.user Change, sec.user Read.
- `svc_sql` SPN'i: `MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433`.
- Win11 domain join, `SRP-Workstations` GPO'su. Varsayılan Disallowed, allowlist açık.
- Kali `/etc/hosts`, nmap ve SMB testleri.

Faz 1:

- `svc_sql` hesabına Replicating Directory Changes ve Changes All verildi, `dsacls` ile bakıldı.
- Win11'de SYSTEM yetkili `VulnSvc` servisi kuruldu. Klasörde `test.user` Full yetkili. `sc start` 1053 döndü, cmd.exe servis binary'si olmadığı için normal.
- `pre-enrichment` snapshot'ı alındı.

Faz 2:

- `svc_legacy` OU=IT altında, `DoesNotRequirePreAuth=True`, parola `Legacy2026!`.
- DC'de `Enable-PSRemoting -Force`, WinRM çalışıyor.
- Win11'de `LAB\Administrator` oturumu açtıktan sonra Switch User ile ayrıldım, sign out yapmadım. `query user` Administrator ID 2, Disc gösteriyordu.
- `helpdesk` OU=IT altında açıldı. `test.user` helpdesk üzerinde Full Control, helpdesk svc_sql üzerinde Full Control. `dsacls` ile doğrulandı.

## O gün eksik kalanlar

- `helpdesk` parolası doğrulanmamıştı. Sonrasında `Str0ng!Pass2026` yapıldı.
- `test.user` aktif oturum ekran görüntüsü yanlışlıkla `vboxuser` oturumunu gösteriyordu.
- C2 ve initial access yoktu.
- ADCS, RBCD, constrained delegation, JEA ve iç segment yoktu.
- Dosya adı `RedTeam_CheatSheet_ITserv_Hybrid_FIXED.html` olarak kalmıştı.
- SRP default, enforcement, gpresult ve blok testi ekran görüntüleri eksikti.
- Görseller `00-ortam-kurulumu` altında dağınıktı.

Bunların neredeyse tamamı advanced kurulumda çözüldü. Kalan eksikler için 04'ün sonundaki notlara bak.

## O günkü saldırı yolları

Kerberoast ve DCSync:

1. `test.user` ile `svc_sql` SPN'ini bul.
2. `GetUserSPNs.py` veya Rubeus ile TGS hash'ini al.
3. `hashcat -m 13100` ile hedefli kelime listesinde çöz. Parola `Summer2026!`.
4. `svc_sql` ile DCSync: `secretsdump.py lab.local/svc_sql:'Summer2026!'@10.0.2.4 -just-dc-ntlm`.
5. Administrator hash ile DC'ye yatay geçiş. WMI, SMB veya WinRM.

ACL zinciri:

1. `test.user` ile `helpdesk` parolasını sıfırla. GenericAll yetkisi var.
2. `helpdesk` ile `svc_sql` parolasını sıfırla.
3. `svc_sql` ile DCSync, sonra DA.

Zayıf servis:

1. `test.user` ile `C:\ProgramData\VulnSvc\svc.exe` dosyasını payload ile değiştir.
2. Servisi başlat veya reboot bekle. SYSTEM payload çalışsın.
3. SYSTEM ile LSASS dump al. Win11'deki Administrator oturumundan DA credential'ı çıkar.
4. DA ile DC'ye geç.

AS-REP yan pratik: `svc_legacy` hash'ini `hashcat -m 18200` ile kır. Parola `Legacy2026!`. Standart kullanıcı, doğrudan DA değil.

## O günkü harici çalışma planı

Lab kurulumu duraklatılınca şu sırayla harici lablara geçilmişti:

1. AD enum, Kerberoast ve ACL: GOAD, Vulnlab, HTB Pro Labs.
2. Windows privesc ve credential: TryHackMe Red Team path, HTB Academy.
3. Kerberos ve domain privesc: CRTP veya CRTE tarzı lablar.
4. C2, payload ve altyapı: Sliver ve Havoc labları.
5. Persistence ve lateral: GOAD, RastaLabs.
6. Raporlama: her lab için not ve ekran görüntüsü.

Harici lab araştırması `02-lab-arastirma-ve-calisma-plani.md` dosyasında.

## O günkü hızlı referans

| Hesap | Parola | Kullanım |
|---|---|---|
| `LAB\Administrator` | `Password123!` | DA |
| `LAB\test.user` | `Password123!` | Foothold |
| `LAB\sec.user` | `Password123!` | SMB Read |
| `LAB\svc_sql` | `Summer2026!` | Kerberoast, DCSync |
| `LAB\svc_legacy` | `Legacy2026!` | AS-REP |
| `LAB\helpdesk` | `Str0ng!Pass2026` | ACL zinciri |

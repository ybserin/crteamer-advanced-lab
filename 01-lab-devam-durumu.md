# CRTeamer Lab — Devam Durumu ve Kaldığımız Yer

| | |
|---|---|
| **Proje** | CRTeamer hazırlığı — lab kurulumu + çalışma planı |
| **Analist** | ybserin |
| **Tarih** | 7 Aralık 2026 |
| **Durum** | Lab kurulumu **duraklatıldı**; sınav çalışmasına geçiş |
| **Önceki doküman** | `00-lab-envanteri-ve-kurulum.md` |
| **Cheat sheet** | `sources/html/RedTeam_CheatSheet_ITserv_Hybrid_FIXED.html` (içerik ybserin, v3.1) |

> Bu dosya, lab kurulumunun bugünkü son halini, tamamlanan/eksik adımları, kimlik bilgilerini, saldırı yollarını ve kaldığımız yerden devam etmek için gereken komutları tek yerde tutar. Amaç: araya zaman girse bile hiçbir şey kaybolmasın.

---

## 1. Kısa Durum Özeti

- **Ortam:** VirtualBox NAT Network (`NAT1`, `10.0.2.0/24`), 3 VM.
- **Domain:** `lab.local` çalışıyor; DC `WIN-AHEKOF54CB1` (`10.0.2.4`).
- **Win11-Client:** `WIN11` (`10.0.2.5`), domain’e katıldı, SRP aktif.
- **Kali:** `10.0.2.3`, keşif/SMB testleri yapıldı.
- **Temel AD:** kullanıcılar, OU’lar, SMB `LabShare`, SPN’li `svc_sql`, SRP GPO tamam.
- **Faz 1 (P0):** `svc_sql` DCSync hakları verildi; Win11’de `VulnSvc` zayıf ACL’li SYSTEM servisi kuruldu.
- **Faz 2 (P1):** `svc_legacy` AS-REP kullanıcısı, DC’de WinRM, Win11’de DA oturumu, `test.user → helpdesk → svc_sql` ACL zinciri kuruldu.
- **Eksik:** helpdesk parolası doğrulanmadı; birkaç kanıt ekran görüntüsü; C2/initial access; Faz 3 (ADCS/delegation/JEA).
- **Sınav çalışması:** Lab kurulumu duraklatıldı; harici hazır lablar ile syllabus çalışılacak. Portföy tamamlama daha sonra.

---

## 2. Envanter (güncel)

### 2.1 VM’ler

| VM | Hostname | IP | Rol |
|---|---|---|---|
| Kali | `kali` | `10.0.2.3` | Saldırgan / analiz |
| WinServer25 | `WIN-AHEKOF54CB1` | `10.0.2.4` | DC, DNS, SMB, WinRM |
| Win11-Client | `WIN11` | `10.0.2.5` | Domain client, SRP |

### 2.2 Kullanıcılar ve parolalar

| Kullanıcı | DN / OU | Parola | Durum / not |
|---|---|---|---|
| Administrator | `CN=Users` | `Password123!` | Domain Admin |
| test.user | `OU=IT` | `Password123!` | Standart kullanıcı; başlangıç foothold |
| sec.user | `OU=HR` | `Password123!` | SMB Read testi |
| svc_sql | `OU=IT` | `Summer2026!` | SPN’li; **DCSync hakkı var** |
| svc_legacy | `OU=IT` | `Legacy2026!` | **AS-REP roastable** (`DoesNotRequirePreAuth=True`) |
| helpdesk | `OU=IT` | ⚠️ belirsiz | İlk `Helpdesk2026!` policy’ye takıldı; `Str0ng!Pass2026` ile resetlenecek |
| Guest / krbtgt | `CN=Users` | — | Varsayılan, disabled |

### 2.3 Ek saldırı yüzeyi (Faz 1/2)

| Bileşen | Konum | Amaç |
|---|---|---|
| `svc_sql` DCSync | Domain ACL | Kerberoast → crack → DCSync → DA |
| `VulnSvc` | Win11 `C:\ProgramData\VulnSvc\svc.exe` | `test.user` binary değiştirir → SYSTEM |
| `svc_legacy` | OU=IT | AS-REP roasting pratiği |
| `helpdesk` ACL | OU=IT | `test.user` GenericAll → parola reset → `svc_sql` GenericAll |
| WinRM | DC | Lateral movement (5985) |
| DA oturumu | Win11 | LSASS’te cached DA credential (Administrator Disc) |

---

## 3. Tamamlananlar (kronolojik)

### 3.1 Modül 0 — temel lab
- AD `lab.local`, DNS, OU’lar (IT/HR/Finance/Workstations), kullanıcılar.
- SMB `LabShare` + izin testleri (test.user Change, sec.user Read).
- SPN’li `svc_sql` (`MSSQLSvc/WIN-AHEKOF54CB1.lab.local:1433`).
- Win11 domain join, SRP GPO (`SRP-Workstations`, default Disallowed + allowlist).
- Kali `/etc/hosts`, nmap, SMB erişim testleri.
- Detaylar: `00-lab-envanteri-ve-kurulum.md`.

### 3.2 Faz 1 — P0
1. **DCSync:** `svc_sql`’e `Replicating Directory Changes` + `Changes All` verildi; `dsacls` ile doğrulandı.
2. **VulnSvc:** Win11’de SYSTEM / AUTO_START servis; `test.user` klasörde F. `sc start` hata 1053 verdi (beklenen; `cmd.exe` servis binary’si değil).
3. Snapshot `pre-enrichment` alındı (Win11 + WinServer).

### 3.3 Faz 2 — P1
1. **svc_legacy:** OU=IT, `DoesNotRequirePreAuth=True`, parola `Legacy2026!`.
2. **WinRM:** DC’de `Enable-PSRemoting -Force`; servis Running, `winrm quickconfig` tamam.
3. **DA oturumu:** Win11’de `LAB\Administrator` ile giriş; `Switch user` ile ayrıldı, **sign out yapılmadı**. `query user` → Administrator ID 2, Disc.
4. **ACL zinciri:** `helpdesk` OU=IT; `test.user` → helpdesk GenericAll; `helpdesk` → svc_sql GenericAll. `dsacls` ile doğrulandı.
   - ⚠️ `New-ADUser helpdesk` ilk denemede parola karmaşıklığına takıldı; kullanıcı yine de oluştu/Enabled görünüyor. `PasswordLastSet` doğrulanmalı ve gerekirse `Str0ng!Pass2026` ile resetlenmeli.

---

## 4. Kanıt / Ekran Görüntüsü Durumu

### 4.1 Mevcut ve doğrulanan yeni görseller
- `00-ortam-kurulumu/20261207_win11_da_session.png` → Administrator Active (DA oturumu).
- `00-ortam-kurulumu/20261207_acl_zinciri_kisa.png` → helpdesk OU=IT, Enabled; test.user/helpdesk FULL CONTROL.
- `00-ortam-kurulumu/win11_vulnsvc_acl.png` → VulnSvc AUTO_START/LocalSystem; test.user F.
- `00-ortam-kurulumu/20261207_win11_testuser_da_session.png` → ⚠️ vboxuser Active gösteriyor; test.user kanıtı değil.

### 4.2 Eksik kanıtlar (öncelik sırası)
| # | Kanıt | Komut | Önerilen dosya |
|---|---|---|---|
| 1 | test.user aktif oturum | Win11 test.user → `query user` | `20261207_win11_testuser_active.png` |
| 2 | DCSync ACL | `dsacls "DC=lab,DC=local" \| Select-String "svc_sql"` | `20261207_dcsync_svc_sql.png` |
| 3 | AS-REP | `Get-ADUser svc_legacy -Properties DoesNotRequirePreAuth` | `20261207_svc_legacy_asrep.png` |
| 4 | WinRM | `Get-Service WinRM` | `20261207_winrm_running.png` |
| 5 | helpdesk parolası | `Get-ADUser helpdesk -Properties Enabled,PasswordLastSet` | `20261207_helpdesk_password.png` |
| 6 | SRP default | GPMC → Security Levels → Disallowed `(Default)` | `20261207_srp_default.png` |
| 7 | SRP enforcement | Enforcement → All users | `20261207_srp_enforcement.png` |
| 8 | SRP gpresult | `gpresult /r /scope:computer` | `20261207_win11_gpresult_srp.png` |
| 9 | SRP blok testi | `cmd /c C:\Temp\np_test.exe` | `20261207_srp_block_test.png` |
| 10 | Domain join | `Get-WmiObject Win32_ComputerSystem` | `20261207_win11_domain_join.png` |
| 11 | Snapshot (opsiyonel) | VirtualBox snapshot ekranı | `20261207_snapshots.png` |

---

## 5. Saldırı Yolları (hazır)

### Yol A — Kerberoast → DCSync (ana yol)
1. `test.user` olarak `svc_sql` SPN’ini bul.
2. `GetUserSPNs.py` / Rubeus ile Kerberoast hash’i al.
3. `hashcat -m 13100` + hedefli wordlist ile `Summer2026!` çöz.
4. `svc_sql` ile DCSync: `secretsdump.py lab.local/svc_sql:'Summer2026!'@10.0.2.4 -just-dc-ntlm`.
5. Administrator NTLM hash ile DC’ye lateral (WMI/SMB/WinRM).

### Yol B — ACL zinciri (alternatif)
1. `test.user` → `helpdesk` parolasını resetle (GenericAll).
2. `helpdesk` olarak giriş → `svc_sql` parolasını resetle (GenericAll).
3. `svc_sql` → DCSync → DA.

### Yol C — Zayıf servis → SYSTEM → LSASS
1. `test.user`, `C:\ProgramData\VulnSvc\svc.exe`’yi payload ile değiştirir.
2. Reboot / servis başlatma → SYSTEM payload.
3. SYSTEM → LSASS dump → Win11’deki Administrator oturumundan DA credential.
4. DA ile DC’ye lateral.

### Yol D — AS-REP (yan pratik)
- `svc_legacy` AS-REP hash → `hashcat -m 18200` → `Legacy2026!`; standart kullanıcı, doğrudan DA değil.

---

## 6. Kaldığımız Yerden Devam — Adım Adım

### 6.1 Önce helpdesk parolasını düzelt
WinServer Admin PowerShell:
```powershell
Get-ADUser helpdesk -Properties Enabled,PasswordLastSet |
  Select-Object Name,Enabled,PasswordLastSet

# PasswordLastSet boş/eskiyse:
Set-ADAccountPassword -Identity helpdesk -NewPassword (ConvertTo-SecureString -AsPlainText "Str0ng!Pass2026" -Force) -Reset
Enable-ADAccount -Identity helpdesk
Get-ADUser helpdesk -Properties Enabled,PasswordLastSet |
  Select-Object Name,Enabled,PasswordLastSet
```

### 6.2 Win11 — test.user oturumu ve kanıtlar
```powershell
# test.user oturumunda
query user
Get-WmiObject -Class Win32_ComputerSystem | Select-Object Name, Domain
gpresult /r /scope:computer
New-Item -ItemType Directory C:\Temp -Force
Copy-Item C:\Windows\System32\notepad.exe C:\Temp\np_test.exe -Force
cmd /c C:\Temp\np_test.exe
```

### 6.3 WinServer — salt okunur kanıtlar
```powershell
dsacls "DC=lab,DC=local" | Select-String "svc_sql"
Get-ADUser svc_legacy -Properties DoesNotRequirePreAuth | Select-Object Name,SamAccountName,DoesNotRequirePreAuth
Get-Service WinRM
```

### 6.4 SRP GUI kanıtları
- `gpmc.msc` → `SRP-Workstations` → Edit → Security Levels → Disallowed `(Default)`.
- Enforcement → Properties → “All software files except libraries” + “All users”.

### 6.5 Sonraki büyük adım — C2 + initial access
- Kali’de Sliver/Havoc; HTTPS listener; staging.
- LNK/ISO/HTA payload → LabShare üzerinden “victim” kullanıcı.
- `test.user` foothold → enumeration → privesc → Kerberoast → DCSync.
- Not: Bu adım, lab kurulumuna devam edildiğinde yapılacak.

---

## 7. Pending / Bilinen Sorunlar

1. **helpdesk parolası:** İlk `Helpdesk2026!` policy’ye takıldı; `Str0ng!Pass2026` ile resetlenmeli. Kullanıcı Enabled görünüyor ama `PasswordLastSet` doğrulanmadı.
2. **test.user ekran görüntüsü:** `20261207_win11_testuser_da_session.png` vboxuser’ı gösteriyor; test.user aktif oturum fotoğrafı yeniden alınmalı.
3. **C2/initial access:** Sliver/Havoc + LNK/ISO henüz kurulmadı.
4. **Faz 3:** ADCS (ESC1/ESC8), RBCD/constrained delegation, JEA/CLM, opsiyonel APP server/trust.
5. **Cheat sheet dosya adı:** İçerik ybserin, fakat dosya adı hâlâ `RedTeam_CheatSheet_ITserv_Hybrid_FIXED.html`; Explorer’dan `RedTeam_CheatSheet_ybserin_Hybrid.html` yapılmalı.
6. **SRP ekran görüntüleri:** default/enforcement/gpresult/blok testi eksik.
7. **Portföy düzeni:** Görseller şu an `00-ortam-kurulumu` altında dağınık; daha sonra README kuralına göre normalize edilecek.

---

## 8. Sınav Çalışma Planı (lab’dan bağımsız)

Lab kurulumu duraklatıldı. Aşağıdaki sırayla harici lab/atölye çalışmalarına geçilecek:

1. **AD enumeration + Kerberoast + ACL** — GOAD / Vulnlab / HTB Pro Labs.
2. **Windows privesc + credential access** — TryHackMe Red Team path, HTB Academy.
3. **Kerberos + domain privesc** — CRTP/CRTE tarzı AD labları.
4. **C2/payload/infra** — Sliver/Havoc labları, HTB Pro Labs.
5. **Persistence/lateral** — GOAD, RastaLabs.
6. **Raporlama** — her lab için not + ekran görüntüsü.

> Harici lab araştırması ve detaylı çalışma planı: **`02-lab-arastirma-ve-calisma-plani.md`**.
> Özet: CRTP lab (yapılandırılmış AD + Sliver C2), GOAD-Light (ücretsiz AD), HTB Pro Labs / Vulnlab (assumed breach + ADCS/EDR), TryHackMe Red Teaming (guided temel).

---

## 9. Hızlı Referans — Kimlik Bilgileri

| Hesap | Parola | Kullanım |
|---|---|---|
| `LAB\Administrator` | `Password123!` | DA |
| `LAB\test.user` | `Password123!` | Foothold |
| `LAB\sec.user` | `Password123!` | SMB read |
| `LAB\svc_sql` | `Summer2026!` | Kerberoast/DCSync |
| `LAB\svc_legacy` | `Legacy2026!` | AS-REP |
| `LAB\helpdesk` | `Str0ng!Pass2026` (reset sonrası) | ACL chain |

---

*Son güncelleme: 7 Aralık 2026 — lab duraklatıldı; sınav çalışmasına geçiş.*

# CRTeamer Lab — Build Katmanı (Tek Komut)

Bu klasör, CRTeamer Advanced Lab'ı kendi VirtualBox ortamınızda kurmak için kullanılır:

- **WinServer25 (DC):** Windows Server 2025 Eval ISO → `VBoxManage unattended install` (Desktop Experience)
- **Win11:** Windows 11 Pro x64 ISO → `VBoxManage unattended install` (EFI + TPM 2.0)
- **Kali:** Resmi Kali VirtualBox imajının VDI dosyası klonlanarak (önerilen) veya deneysel olarak Kali ISO'dan unattended kurulum

> **Durum: Beta.** Bu repoda doğrulananlar: tüm PowerShell script'lerinin sözdizimi, `-DryRun` planı, `VBoxManage unattended detect` ile Windows Server 2025 Eval (en-US, index #2 Desktop Experience) ve Windows 11 Pro (tr-TR, index #4) ISO'larının desteklendiğinin tespiti, SRP GPO yedeğinin alınması. **Gerçek sıfırdan VM kurulumu + provisioning bu repoda uçtan uca çalıştırılmadı** (mevcut lab manuel + `advanced-setup/` script'leriyle kuruldu). İlk çalıştırmada sorun çıkarsa `build\output\build.log` ve VM içi `C:\Windows\Temp\*.log` dosyalarına bakın.

---

## 1. Ne yapar?

Sıra:

1. VirtualBox 7.2+ ve `VBoxManage.exe` kontrolü; ISO'ları `unattended detect` ile doğrulama ve dil/index otomatik seçimi (tr-TR ISO'ya `en_US` göndermez).
2. `NAT1` (10.0.2.0/24, DHCP açık) NAT Network'ü + `2223 → 10.0.2.3:22` port yönlendirmesi; `LAB-INT` internal network.
3. **WinServer25:** BIOS, 6 GB RAM, 2 CPU, 60 GB disk, NIC1=NAT1, NIC2=LAB-INT. Unattended kurulum sonrası:
   - `winserver-stage1.ps1` — NIC1 10.0.2.4, NIC2 10.10.0.4, AD DS ormanı `lab.local` (reboot)
   - `winserver-stage2.ps1` — GPMC + IIS/WebAdministration, OU'lar, kullanıcılar (`test.user`, `sec.user`, `svc_sql`, `svc_legacy`, `helpdesk`), LabShare + HTA/LNK, ACL zinciri, DCSync hakları, **SRP-Workstations GPO** yedeğinin import'u (`srp-gpo.zip`)
   - `10-ad-setup.ps1` — `svc_web`, `svc_krb`, SPN'ler, constrained delegation, `WS02$`, MachineAccountQuota, DNS kayıtları, SMB signing, Kali→DC WinRM blok, JEA
   - `11-ad-fix.ps1`, `12b-adcs-config.ps1` (CA `LAB-CA`, User şablonu ESC1), `16-fix-web-enroll.ps1` (ESC8 HTTP: `sslFlags=None`, Windows Auth açık/Anon kapalı), `36-internal-net-config.ps1` (IIS 10.10.0.4:8080, flag)
4. **Win11:** EFI + TPM 2.0, 4 GB RAM, 2 CPU, 80 GB disk, NIC1=NAT1, NIC2=LAB-INT. Unattended kurulum sonrası:
   - `win11-stage1.ps1` — NIC1 10.0.2.5, NIC2 10.10.0.5, domain join (`OU=Workstations`, reboot)
   - `20-win11-setup.ps1`, `21-win11-dll-fix.ps1` — WinRM/RDP/SMB kuralları, `VulnImpSvc`, `WeakConfigSvc`, `VulnUnquoted`, `VulnBackupTask`, `VulnDllTask`, PowerShell logları
   - `win11-extra.ps1` — `VulnSvc` (weak ACL + test.user yazabilir binary), `VulnSvc`/`VulnUnquoted` `DEMAND_START`, `WinRM` `AUTO_START`
   - `37-internal-net-config.ps1` — flag'ler, PS logging, iç segment testi
   - Sonra DC'de `18-rbcd.ps1` çalıştırılır (WIN11 nesnesi artık mevcut): `WIN11$ → WS02$` RBCD
5. **Kali:** NIC1=NAT1, **NIC2 yok** (iç segmente yalnızca Win11 pivotu ile erişilir). Önerilen yol `-KaliVdi`: resmi Kali VirtualBox VDI'sını klonlar, `10.0.2.3` statik IP verir, `30-kali-setup.sh` (hosts, nginx portal/files/SNI redirector, Sliver, chisel, Windows araçları), `kali-finish.sh` (payload derleme, staging, Sliver HTTPS listener 127.0.0.1:8443), ardından healthcheck çalıştırır.
6. Tüm adımlar `build\output\build.log` dosyasına yazılır.

---

## 2. Gereksinimler

| Gereksinim | Not |
|---|---|
| Windows 10/11 host | PowerShell 5.1+ |
| VirtualBox **7.2+** | `VBoxManage.exe`; test edilen sürüm 7.2.24 |
| Windows Server 2025 Eval ISO | en-US örnek: `windows-server-2025-eval.iso`; Desktop Experience otomatik seçilir |
| Windows 11 Pro x64 ISO | tr-TR veya en-US; dil otomatik algılanır, `Windows 11 Pro` image index'i otomatik bulunur |
| Kali **VirtualBox imajı** (önerilen) | Resmi `kali-linux-*-virtualbox-amd64.7z` arşivinden çıkan `.vdi` dosyası. Varsayılan giriş: `kali / kali` |
| Disk | ~200–250 GB boş alan (dinamik diskler + Kali VDI kopyası) |
| RAM | En az 16 GB (3 VM); 24–32 GB önerilir |
| İnternet | Kali apt/Sliver/araç indirmeleri, mingw-w64 ve payload derleme |
| Süre | Tahmini 45–90 dk (Windows kurulumları + ADCS + Kali araç kurulumu) |

ISO/imajları resmi kaynaklardan kendiniz sağlarsınız (lisans sorumluluğu size aittir). Kali VirtualBox imajları: `https://www.kali.org/get-kali/#kali-virtual-machines` (arşivi 7-Zip ile açıp `.vdi` dosyasını veya klasörü kullanın; imajı açık bir VM'den klonlamayın).

> **Not:** Kali ISO'dan `VBoxManage unattended install` (Debian preseed) desteği garanti değildir; `-KaliIso` deneysel olarak bırakılmıştır. Önerilen yol `-KaliVdi`.

---

## 3. Kullanım

### Dry-run (VM oluşturmaz; ISO dil/destek tespitini gerçekten çalıştırır)
```powershell
cd build
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -KaliVdi   "C:\isos\kali-linux-2026.2-virtualbox-amd64\kali-linux-2026.2-virtualbox-amd64.vdi" `
  -DryRun
```

### Tam build (resmi Kali VDI klonu ile)
```powershell
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -KaliVdi   "C:\isos\kali-linux-2026.2-virtualbox-amd64\kali-linux-2026.2-virtualbox-amd64.vdi"
```

### Sadece Windows VM'leri (Kali'yi sonra eklemek/manuel kurmak için)
```powershell
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -SkipKali
```

### Parametreler

| Parametre | Varsayılan | Açıklama |
|---|---|---|
| `-ServerIso` / `-Win11Iso` / `-KaliIso` | — | ISO yolları (`-KaliIso` deneysel) |
| `-KaliVdi` | — | Resmi Kali VirtualBox VDI yolu (önerilen) |
| `-KaliVdiUser` / `-KaliVdiPassword` | `kali` / `kali` | Resmi imajın giriş bilgileri (GuestControl + sudo için) |
| `-KaliUser` | `kali` | Kali üzerinde staging/Sliver config oluşturulacak mevcut kullanıcı |
| `-WorkDir` | `build\output` | VM diskleri, bundle'lar, `build.log` |
| `-NatNetwork` / `-IntNet` | `NAT1` / `LAB-INT` | Ağ adları |
| `-LabPassword` | `Password123!` | Unattended parola; **provision script'leri `Password123!` sabitine göre yazılmıştır**, değiştirirken script'leri de güncellemeniz gerekir |
| `-ServerHostname` | `WIN-AHEKOF54CB1` | SPN/ACL script'lerinde sabit geçtiği için değiştirmeyin |
| `-ServerLocale` / `-Win11Locale` (+ `Country`, `TimeZone`) | otomatik | Boşsa ISO dilinden (`tr-TR` → `tr_TR`/`TR`, `en-US` → `en_US`/`US`) |
| `-ServerImageIndex` / `-Win11ImageIndex` | `0` (otomatik) | 0 = ISO image listesinden otomatik seç; elle sabitlemek için 1-tabanlı indeks |
| `-ServerMemMB` / `-Win11MemMB` / `-KaliMemMB` | 6144 / 4096 / 6144 | RAM |
| `-ServerCpus` / `-Win11Cpus` / `-KaliCpus` | 2 / 2 / 2 | vCPU |
| `-SkipServer` / `-SkipWin11` / `-SkipKali` | — | İlgili VM aşamasını atla |
| `-SkipProvision` | — | Sadece OS kur/Kali klonla; provisioning script'lerini çalıştırma |
| `-DryRun` | — | Planı yazdır; VM oluşturma/clone/install yapma |
| `-Force` | — | Aynı adlı VM varsa (`WinServer25`, `Win11`, `Kali`) silip yeniden oluştur (dikkat: diskleri silinir) |

Aynı adlı VM zaten varsa ve `-Force` verilmediyse o aşama atlanır (`VM already exists, skipping create`). Yarım kalan bir aşamayı sürdürmek için ilgili VM çalışır durumdayken `-SkipServer`/`-SkipWin11`/`-SkipKali` ve gerekirse `-Force` kullanın.

---

## 4. Kurulum Sonrası

1. VirtualBox Manager'da üç VM'i kontrol edin; Kali'de healthcheck:
   ```bash
   sudo bash /tmp/48-healthcheck.sh
   ```
2. Not: Mevcut lab dokümanlarında (`04`, `05`) Kali kullanıcısı `ybserin` geçer. Bu build resmi Kali imajının varsayılan `kali` kullanıcısını kullanır; `/home/ybserin/.sliver-client/...` gibi yolları `/home/kali/...` olarak okuyun (veya imajınızdaki kullanıcı adı farklıysa `-KaliUser` / `-KaliVdiUser` verin).
3. Temiz snapshot alın (VM'ler kapalıyken veya GUI'den; `VBoxManage snapshot --live` kullanmayın):
   - Kali: `advanced-lab-v4` benzeri
   - WinServer25: `advanced-lab-v3` benzeri
   - Win11: `advanced-lab-v5` benzeri
4. Sınav provası için `06-senaryo-kitapcigi.md` ve `07-metodoloji.md` ile başlayın.
5. Win11'de Defender `PrintSpoofer64.exe`'yi engelleyebilir (mevcut labda da gözlendi; `VulnImpSvc` LocalService/`SeImpersonate` doğrulaması ve alternatif araç notları `05` dokümanındadır). `helper_test.dll` ve `svc_imp.exe` Kali'de `mingw-w64` varsa kaynaktan derlenir (`advanced-setup/payloads/`).

---

## 5. Bilinen Sınırlamalar / Sorun Giderme

- **Uçtan uca test edilmedi:** Yukarıdaki sıra ve script'ler mantıksal olarak doğrulandı; gerçek VM kurulumu bu repoda çalıştırılmadı. İlk çalıştırmada bir adım durursa:
  - `build\output\build.log` (host tarafı komutlar + çıktılar)
  - WinServer: `C:\Windows\Temp\winserver-stage1.log`, `winserver-stage2.log`, `crteamer-adv-winserver.log`, `crteamer-adv-adcs*.log`
  - Win11: `C:\Windows\Temp\win11-stage1.log`, `crteamer-adv-win11.log`, `win11-extra.log`
  - Kali: `/tmp/sliver-install.log`, `/tmp/sliver-operator.log`
- **GuestControl / Guest Additions:** Provisioning `VBoxManage guestcontrol` kullanır. Windows'lar `--install-additions` ile kurulur; Kali'nin resmi VirtualBox imajında Guest Additions hazırdır. `Wait-...Guest` zaman aşımına düşerse `VBoxManage showvminfo <VM>` ve VM penceresinden (headless ise `startvm <VM> --type separate` ile açıp) Guest Additions/servis durumunu kontrol edin.
- **Kali VDI:** Resmi imajın giriş bilgileri farklıysa `-KaliVdiUser/-KaliVdiPassword` verin. VDI klonu disk alanı ister; kaynak VDI başka bir VM'de açıkken klonlamayın. `kali-network.sh` statik IP'yi NetworkManager (`nmcli`) varsa onunla, yoksa netplan/ip ile ayarlar; NAT port yönlendirmesi `10.0.2.3:22`'ye bakar.
- **Windows Server/Win11 unattended:** `--admin-password=Password123!` Windows Administrator parolasını belirler; ilk yükseltmeden sonra `LAB\Administrator / Password123!` beklenir. Unattended sırasında `Desktop Experience` (index #2) ve `Windows 11 Pro` (index #4) seçimi ISO'ya göre otomatik yapılır; farklı ISO'larda `-ServerImageIndex`/`-Win11ImageIndex` ile elle verin.
- **SRP GPO:** `build/provision/srp-gpo.zip` çalışan labdan `Backup-GPO` ile alınmış yedektir (`GPO ID` backup içinde `lab.local` domainine bağlıdır). Import başarısız olursa `winserver-stage2.log` içindeki `GPO import error` satırına bakın; GPMC `Install-WindowsFeature GPMC` ile stage2 içinde kurulur.
- **Kali ISO:** `-KaliIso` destekleniyorsa Debian preseed ile dener; Kali kurulum mediası VirtualBox tarafından "unattended supported" görülmezse script hata verir → `-KaliVdi` kullanın.
- **Kali payload araçları:** `30-kali-setup.sh` içindeki Windows araç indirmeleri (GitHub) internet gerektirir ve yol değişikliklerinde başarısız olabilir; eksik araçları `http://files.lab.local/tools/` üzerinden sonra tamamlayabilirsiniz.
- **Kaynaklar:** `build/provision/export-gpo.ps1` çalışan bir DC'den SRP GPO yedeğini yeniden dışa aktarmak için referanstır.

---

## 6. Klasör Yapısı

```
build/
├── README.md
├── build-lab.ps1                 # Tek komut orkestratör (PowerShell 5.1+)
└── provision/
    ├── winserver-stage1.ps1      # Ağ + AD DS orman kurulumu (reboot)
    ├── winserver-stage2.ps1      # GPMC/IIS, OU/kullanıcı/ACL/DCSync/share/GPO/HTA-LNK
    ├── win11-stage1.ps1          # Ağ + domain join (reboot)
    ├── win11-extra.ps1           # VulnSvc + servis boot düzenlemeleri
    ├── kali-network.sh           # Kali statik IP 10.0.2.3 (nmcli/netplan/ip)
    ├── kali-finish.sh            # Payload derleme + staging + Sliver listener
    ├── unzip.ps1                 # Guest bundle açıcı
    ├── srp-gpo.zip               # SRP-Workstations GPO yedeği (çalışan labdan)
    └── export-gpo.ps1            # (referans) GPO yedeğini yeniden dışa aktarma
```

`advanced-setup/` altındaki script'ler build tarafından VM'lere kopyalanıp çalıştırılır; bu klasör onların üzerine kurulu orkestrasyonu ve eksik kalan base kurulum adımlarını sağlar.

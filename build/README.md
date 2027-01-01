# Lab build scriptleri

Bu klasördeki scriptler labı kendi VirtualBox ortamında baştan kurmak için. Windows Server 2025 Eval ve Windows 11 Pro ISO'ları VirtualBox'ın unattended kurulumuyla yükleniyor. Kali'yi resmi Kali VirtualBox imajının VDI dosyasından klonlamak en sağlam yol. Kali ISO'suyla unattended kurulum da var ama deneysel.

Durum: Scriptlerin PowerShell ve bash sözdizimi kontrol edildi. `-DryRun` ile plan çıktısı alındı. Windows Server 2025 Eval ve Windows 11 Pro ISO'larının VirtualBox tarafından desteklendiği `unattended detect` ile doğrulandı. Gerçek sıfırdan kurulumu ve provisioning'i uçtan uca çalıştırmadım. İlk denemede bir yerde takılırsa `build\output\build.log` dosyasına ve VM içindeki `C:\Windows\Temp\*.log` dosyalarına bak.

## Neler yapıyor

1. VirtualBox 7.2 veya üstünü ve ISO'ları kontrol ediyor. ISO dilini ve Windows image index'ini otomatik seçiyor. Türkçe Windows 11 ISO'suna `en_US` göndermiyor.
2. `NAT1` NAT Network'ünü `10.0.2.0/24` için kuruyor, DHCP'yi açıyor ve `2223` portunu `10.0.2.3:22` adresine yönlendiriyor. `LAB-INT` internal ağı da hazırlanıyor.
3. WinServer25 VM'ini BIOS, 6 GB RAM, 2 CPU ve 60 GB diskle kuruyor. NIC1 `NAT1`, NIC2 `LAB-INT` oluyor. Windows kurulduktan sonra sırayla şunlar çalışıyor:
   - `winserver-stage1.ps1`: NIC1'e `10.0.2.4`, NIC2'ye `10.10.0.4` veriyor ve `lab.local` ormanını kuruyor. Ardından reboot geliyor.
   - `winserver-stage2.ps1`: GPMC ve IIS bileşenlerini kuruyor. OU'ları, kullanıcıları, LabShare'i, HTA/LNK dosyalarını, ACL zincirini, DCSync haklarını ve `SRP-Workstations` GPO'sunu hazırlıyor.
   - `10-ad-setup.ps1`: `svc_web`, `svc_krb`, SPN'leri, constrained delegation'ı, `WS02$` hesabını, MachineAccountQuota'yı, DNS kayıtlarını, SMB signing ayarını, Kali'den DC'ye WinRM bloğunu ve JEA endpoint'ini ayarlıyor.
   - `11-ad-fix.ps1`, `12b-adcs-config.ps1`, `16-fix-web-enroll.ps1`, `36-internal-net-config.ps1`: `LAB-CA`, ESC1 için User şablonu, HTTP CertSrv ayarları, `10.10.0.4:8080` üzerindeki InternalMgmt sitesi ve flag dosyaları.
4. Win11 VM'ini EFI ve TPM 2.0 ile, 4 GB RAM, 2 CPU ve 80 GB diskle kuruyor. İki NIC'i de bağlı. Kurulumdan sonra:
   - `win11-stage1.ps1`: `10.0.2.5` ve `10.10.0.5` IP'lerini veriyor, makineyi `OU=Workstations` altına join ediyor ve reboot ediyor.
   - `20-win11-setup.ps1` ve `21-win11-dll-fix.ps1`: WinRM, RDP ve SMB kurallarını ekliyor. `VulnImpSvc`, `WeakConfigSvc`, `VulnUnquoted`, `VulnBackupTask` ve `VulnDllTask` yüzeylerini kuruyor. PowerShell loglarını açıyor.
   - `win11-extra.ps1`: `VulnSvc` servisini kuruyor, `VulnSvc` ve `VulnUnquoted` servislerini `DEMAND_START` yapıyor, WinRM'i `AUTO_START` yapıyor.
   - `37-internal-net-config.ps1`: flag dosyalarını yazıyor ve iç segment erişimini test ediyor.
   - Win11 join olduktan sonra DC'de `18-rbcd.ps1` çalışıyor ve `WIN11$` üzerinde `WS02$` için RBCD ayarlanıyor.
5. Kali'yi resmi VirtualBox imajından klonluyor. NIC1 `NAT1`, ikinci NIC yok; iç ağa sadece Win11 pivotuyla gidilebiliyor. `kali-network.sh` statik `10.0.2.3` IP'sini veriyor. `30-kali-setup.sh` hosts kayıtlarını, Nginx sitelerini, SNI redirector'u, Sliver'ı, chisel'ı ve Windows araçlarını kuruyor. `kali-finish.sh` payload'ları derliyor, staging dosyalarını yerleştiriyor ve Sliver HTTPS listener'ını `127.0.0.1:8443` üzerinde başlatıyor. Sonra healthcheck çalışıyor.
6. Bütün çıktılar `build\output\build.log` dosyasına yazılıyor.

## Gereksinimler

Windows 10 veya 11 bir host, PowerShell 5.1 ve VirtualBox 7.2 veya üstü gerekiyor. Test ettiğim sürüm VirtualBox 7.2.24.

ISO'lar:

- Windows Server 2025 Eval. Ben en-US ISO ile denedim, Desktop Experience image'ı otomatik seçiliyor.
- Windows 11 Pro x64. Türkçe veya İngilizce olabilir. Dil otomatik algılanıyor.
- Kali için resmi `kali-linux-*-virtualbox-amd64.7z` arşivinden çıkan VDI dosyası. Varsayılan giriş `kali / kali`.

Disk tarafında 200-250 GB boş yer iyi olur. Dinamik diskler ve Kali VDI kopyası büyüyor. Üç VM birlikte çalışacağı için en az 16 GB RAM gerekli, 24-32 GB daha rahat. Kali'nin paketleri, Sliver, araç indirmeleri ve mingw-w64 için internet lazım. Tahmini süre 45-90 dakika.

ISO ve imajları resmi kaynaklardan kendin indirmelisin. Kali imajları için `https://www.kali.org/get-kali/#kali-virtual-machines` adresine bak. 7-Zip ile arşivi açıp `.vdi` dosyasını kullanabilirsin. Kaynak VDI başka bir VM'de açıkken klonlama.

## Kullanım

Önce planı görmek için:

```powershell
cd build
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -KaliVdi   "C:\isos\kali-linux-2026.2-virtualbox-amd64\kali-linux-2026.2-virtualbox-amd64.vdi" `
  -DryRun
```

`-DryRun` VM oluşturmuyor ama ISO'ları gerçekten okuyor. Dil ve image index tespiti çalışıyor.

Tam kurulum için aynı komutu `-DryRun` olmadan çalıştır:

```powershell
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -KaliVdi   "C:\isos\kali-linux-2026.2-virtualbox-amd64\kali-linux-2026.2-virtualbox-amd64.vdi"
```

Sadece Windows makinelerini kurup Kali'yi sonra eklemek istersen `-SkipKali` ekle:

```powershell
powershell -ExecutionPolicy Bypass -File .\build-lab.ps1 `
  -ServerIso "C:\isos\windows-server-2025-eval.iso" `
  -Win11Iso  "C:\isos\Windows11_Client_x64_tr-tr_26300_9457.iso" `
  -SkipKali
```

### Parametreler

| Parametre | Varsayılan | Ne işe yarıyor |
|---|---|---|
| `-ServerIso` | yok | Windows Server 2025 ISO yolu |
| `-Win11Iso` | yok | Windows 11 Pro ISO yolu |
| `-KaliVdi` | yok | Resmi Kali VirtualBox VDI dosyası |
| `-KaliIso` | yok | Kali ISO'su ile unattended kurulum denemesi. Deneysel. |
| `-KaliVdiUser` | `kali` | Kali imajındaki kullanıcı |
| `-KaliVdiPassword` | `kali` | Kali imajındaki kullanıcının parolası |
| `-KaliUser` | `kali` | Kali içinde staging ve Sliver config oluşturulacak kullanıcı |
| `-WorkDir` | `build\output` | VM diskleri, bundle dosyaları ve `build.log` burada |
| `-NatNetwork` | `NAT1` | NAT Network adı |
| `-IntNet` | `LAB-INT` | Internal network adı |
| `-LabPassword` | `Password123!` | Windows kurulumunda kullanılan parola |
| `-ServerHostname` | `WIN-AHEKOF54CB1` | DC adı |
| `-ServerLocale`, `-Win11Locale` | otomatik | ISO dilinden türetiliyor |
| `-ServerCountry`, `-Win11Country` | otomatik | ISO dilinden türetiliyor |
| `-ServerTimeZone`, `-Win11TimeZone` | `UTC` | Windows saat dilimi |
| `-ServerImageIndex`, `-Win11ImageIndex` | `0` | 0 otomatik seçim demek |
| `-ServerMemMB`, `-Win11MemMB`, `-KaliMemMB` | 6144, 4096, 6144 | RAM |
| `-ServerCpus`, `-Win11Cpus`, `-KaliCpus` | 2, 2, 2 | vCPU |
| `-SkipServer`, `-SkipWin11`, `-SkipKali` | kapalı | İlgili aşamayı atla |
| `-SkipProvision` | kapalı | Sadece kurulum veya klon yap, scriptleri çalıştırma |
| `-DryRun` | kapalı | Planı yazdır, VM oluşturma |
| `-Force` | kapalı | Aynı isimli VM varsa silip baştan kurar |

`-LabPassword` değerini değiştirirsen provisioning scriptlerini de düzeltmen gerekir. İçlerinde `Password123!` sabit geçiyor. `-ServerHostname` de SPN ve ACL scriptlerinde sabit yazılı. Varsayılan değerlerle bırak.

Aynı isimli VM varsa ve `-Force` vermediysen script o aşamayı atlıyor. Yarım kalan bir kuruluma devam ederken VM çalışır durumdaysa ilgili aşamayı `-SkipServer`, `-SkipWin11` veya `-SkipKali` ile atlayabilirsin.

## Kurulumdan sonra

VirtualBox Manager'da üç VM'i kontrol et. Kali'de healthcheck'i çalıştır:

```bash
sudo bash /tmp/48-healthcheck.sh
```

Dokümanlarda Kali kullanıcısı olarak `ybserin` geçiyor. Bu build resmi imajın `kali` kullanıcısını kullanıyor. `/home/ybserin/...` yazan yolları `/home/kali/...` olarak düşünmen gerekir. İmajındaki kullanıcı farklıysa `-KaliUser` ve `-KaliVdiUser` ver.

Snapshot'ları VM'ler kapalıyken al. `VBoxManage snapshot --live` bu ortamda takıldı, kullanma. İsimleri mevcut labdaki gibi tutabilirsin: Kali `advanced-lab-v4`, WinServer25 `advanced-lab-v3`, Win11 `advanced-lab-v5`.

Win11'de Defender `PrintSpoofer64.exe` dosyasını engelleyebilir. Mevcut labda da engellemişti. `VulnImpSvc` üzerinden LocalService yetkisi alma adımı çalışıyor, LocalService'den SYSTEM'e geçişte başka bir araç denemek gerekir. Ayrıntılar `05-cozum-anahtari-ve-walkthrough.md` dosyasında. `helper_test.dll` ve `svc_imp.exe` Kali'de mingw-w64 varsa kaynaktan derleniyor.

## Takıldığın yerler

Loglar:

- Host tarafı: `build\output\build.log`
- WinServer: `C:\Windows\Temp\winserver-stage1.log`, `winserver-stage2.log`, `crteamer-adv-winserver.log`, `crteamer-adv-adcs*.log`
- Win11: `C:\Windows\Temp\win11-stage1.log`, `crteamer-adv-win11.log`, `win11-extra.log`
- Kali: `/tmp/sliver-install.log` ve `/tmp/sliver-operator.log`

Provisioning `VBoxManage guestcontrol` ile yapılıyor. Windows'lara Guest Additions `--install-additions` ile kuruluyor. Kali'nin resmi VirtualBox imajında Guest Additions hazır geliyor. Guest kontrolü zaman aşımına düşerse `VBoxManage showvminfo <VM>` ile VM durumuna bak. Headless çalışan VM'i görmek için `VBoxManage startvm <VM> --type separate` kullanabilirsin.

Kali VDI kullanırken imajın kullanıcı adı veya parolası farklıysa `-KaliVdiUser` ve `-KaliVdiPassword` ver. VDI klonu disk yer kaplar. Kaynak VDI başka bir VM'de açıkken klonlama.

Windows kurulumunda Administrator parolası `Password123!` oluyor. İlk yükseltmeden sonra `LAB\Administrator` ile bu parolayı kullanabilirsin. Desktop Experience image'ı ve Windows 11 Pro image'ı otomatik seçiliyor. Farklı bir ISO kullanırsan `-ServerImageIndex` veya `-Win11ImageIndex` ile index'i elle verebilirsin.

`srp-gpo.zip` çalışan labdan alınmış bir GPO yedeği. Import sırasında sorun olursa `winserver-stage2.log` içinde `GPO import error` satırına bak. GPMC stage2 içinde kuruluyor.

Kali ISO'suyla unattended kurulum her Kali sürümünde çalışmıyor. VirtualBox ISO'yu desteklemiyorsa script hata verir. Böyle bir durumda `-KaliVdi` kullan.

`30-kali-setup.sh` içindeki araç indirmeleri GitHub'a bağlı. İnternet yoksa veya indirme adresi değiştiyse eksik araçları sonradan `http://files.lab.local/tools/` altına koyabilirsin. `export-gpo.ps1` çalışan bir DC'den SRP GPO'sunu tekrar dışa aktarmak için duruyor.

## Klasör yapısı

```
build/
├── README.md
├── build-lab.ps1
└── provision/
    ├── winserver-stage1.ps1
    ├── winserver-stage2.ps1
    ├── win11-stage1.ps1
    ├── win11-extra.ps1
    ├── kali-network.sh
    ├── kali-finish.sh
    ├── unzip.ps1
    ├── srp-gpo.zip
    └── export-gpo.ps1
```

`advanced-setup/` altındaki scriptler build tarafından VM'lere kopyalanıp çalıştırılıyor. Bu klasördeki dosyalar yapılandırmanın geri kalanını tamamlıyor.

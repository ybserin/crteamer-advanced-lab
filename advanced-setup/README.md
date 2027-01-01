# Advanced Lab Setup Scripts

Bu klasör, `04-advanced-lab-kurulumu.md` ve `05-cozum-anahtari-ve-walkthrough.md` dokümanlarında anlatılan yapılandırmanın script arşividir. Bazı script'ler geliştirme sırasında birden fazla kez çalıştırıldı; final durum snapshot'larda saklıdır.

## Klasörler

| Klasör | İçerik |
|---|---|
| `winserver/` | AD kullanıcıları, SPN, delegation, RBCD, DNS, JEA, ADCS, internal segment, RBAC flag |
| `win11/` | WinRM/RDP/firewall, servisler, scheduled task'lar, DLL hijack, WinRM boot fix, healthcheck |
| `kali/` | Sliver/Nginx/staging kurulumu, DCSync doğrulaması, healthcheck |
| `payloads/` | `helper.c`, `svc_imp.c` gibi lab payload kaynakları |
| `initial-access/` | HTA/LNK içerik kayıtları |

## Uygulama Sırası (özet)

1. `winserver/10-ad-setup.ps1` → `11-ad-fix.ps1` → `12b-adcs-config.ps1` → `18-rbcd.ps1`
2. `win11/20-win11-setup.ps1` → `21-win11-dll-fix.ps1` → `24/26` privesc doğrulama
3. `kali/30-kali-setup.sh` (Nginx, Sliver, araçlar, kelime listeleri)
4. Internal segment: `winserver/36-internal-net-config.ps1` + `win11/37-internal-net-config.ps1` (VM NIC2'leri `LAB-INT` intnet'e bağlı olmalı)
5. Son düzeltmeler: `win11/43-winrm-delayed.ps1`/`45-service-boot-fix.ps1`/`46-vulnsvc-acl.ps1`

## Notlar

- Script'ler `C:\Windows\Temp` üzerinden GuestControl veya Kali SSH ile çalıştırılmak üzere yazıldı.
- `scripts` içindeki lab parolaları yalnızca izole eğitim ortamı içindir.
- Son doğrulanmış durum: Kali `advanced-lab-v4` (araç erişimi final), WinServer25 `advanced-lab-v3`, Win11 `advanced-lab-v5`.

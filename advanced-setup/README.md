# Kurulum scriptleri

Bu klasörde lab kurulurken kullandığım scriptler var. Bazılarını geliştirirken birkaç kez çalıştırdım. Son durum snapshot'larda saklı. Kurulum sırası ve ne yaptıkları `04-advanced-lab-kurulumu.md` ile `05-cozum-anahtari-ve-walkthrough.md` dosyalarında anlatılıyor.

Klasörler:

- `winserver/`: AD kullanıcıları, SPN, delegation, RBCD, DNS, JEA, ADCS, iç segment ve flag ayarları.
- `win11/`: WinRM, RDP, firewall, servisler, zamanlanmış görevler, DLL hijack, WinRM boot düzeltmeleri ve doğrulama scriptleri.
- `kali/`: Nginx, Sliver, staging, DCSync doğrulaması ve healthcheck.
- `payloads/`: `helper.c` ve `svc_imp.c` kaynakları.
- `initial-access/`: HTA ve LNK dosyaları.

Yaklaşık sıra şöyle:

1. `winserver/10-ad-setup.ps1`, `11-ad-fix.ps1`, `12b-adcs-config.ps1`. RBCD için `18-rbcd.ps1` Win11 domain join olduktan sonra çalışmalı.
2. `win11/20-win11-setup.ps1`, `21-win11-dll-fix.ps1` ve privesc doğrulama scriptleri.
3. `kali/30-kali-setup.sh`.
4. İç segment için `winserver/36-internal-net-config.ps1` ve `win11/37-internal-net-config.ps1`. İki VM'in ikinci NIC'i `LAB-INT` ağına bağlı olmalı.
5. Son düzeltmeler: `win11/45-service-boot-fix.ps1`, `46-vulnsvc-acl.ps1` ve gerekirse `43-winrm-delayed.ps1`.

Scriptleri çoğunlukla `C:\Windows\Temp` üzerinden `VBoxManage guestcontrol` ile çalıştırdım. Kali tarafında SSH kullandım. İçlerindeki parolalar sadece bu lab için.

Son doğrulanan snapshot'lar: Kali `advanced-lab-v4`, WinServer25 `advanced-lab-v3`, Win11 `advanced-lab-v5`.

# CRTeamer Advanced Lab

A multi-stage, exam-grade Active Directory / Windows red team lab built on VirtualBox (Kali + Windows Server 2025 + Windows 11).

> **Not:** VM diskleri/snapshot'lar bu repoda yoktur (boyut nedeniyle). Repo; kurulum script'leri, yapılandırma kayıtları, senaryo, metodoloji, çözüm anahtarı ve cheat sheet'i içerir. VM'ler kendi host'unda kalır.
>
> **Bağımsız / resmi olmayan çalışma:** Bu repo, CRTeamer sertifikasına hazırlık için oluşturulmuş bağımsız bir eğitim labıdır. CRTeamer veya ilgili sertifika kurumuyla bağlantılı ya da onun tarafından onaylanmış değildir. "CRTeamer" adı yalnızca hazırlık amacını belirtmek için kullanılmıştır; resmi sınav soruları, kurs materyalleri, logo veya marka görselleri içermez. Üçüncü taraf araçlar, markalar ve işletim sistemi imajları için [`NOTICE.md`](NOTICE.md) dosyasına bakın.

---

## 1. Ne var?

- **3 VM:** Kali (10.0.2.3), WinServer25 (10.0.2.4 / 10.10.0.4), Win11 (10.0.2.5 / 10.10.0.5)
- **2 ağ:** `NAT1` (10.0.2.0/24) ve `LAB-INT` (10.10.0.0/24, Win11 dual-homed pivot)
- **AD / Windows / ADCS:** `lab.local`, ACL zinciri, DCSync, Kerberoast, AS-REP, constrained delegation, RBCD, ADCS ESC1/ESC15, Web Enrollment ESC8 (HTTP), JEA
- **Win11:** SRP, Defender, LSA Protection (`RunAsPPL=2`), birden fazla privesc yüzeyi (servis/görev/DLL/token)
- **C2 / Infra:** Sliver C2 + Nginx SNI redirector + staging web (`files.lab.local`), portal, Chisel SOCKS pivot
- **Flag tabanlı senaryo:** 4 aşamalı flag (foothold, local SYSTEM, domain admin, internal pivot)
- **Dokümantasyon:** kurulum, senaryo, metodoloji, çözüm anahtarı, HTML cheat sheet

## 2. Dokümanlar

| Dosya | Amaç |
|---|---|
| [`00-lab-envanteri-ve-kurulum.md`](00-lab-envanteri-ve-kurulum.md) | İlk lab envanteri (Modül 0 / Faz 1) |
| [`01-lab-devam-durumu.md`](01-lab-devam-durumu.md) | Önceki durum ve kaldığı yer |
| [`04-advanced-lab-kurulumu.md`](04-advanced-lab-kurulumu.md) | Advanced lab kurulumu, doğrulamalar, snapshot'lar |
| [`05-cozum-anahtari-ve-walkthrough.md`](05-cozum-anahtari-ve-walkthrough.md) | Çözüm anahtarı / adım adım walkthrough (sınav pratiğinde geç bak!) |
| [`06-senaryo-kitapcigi.md`](06-senaryo-kitapcigi.md) | 5 saatlik sınav provası senaryosu ve kuralları |
| [`07-metodoloji.md`](07-metodoloji.md) | Çalışma metodolojisi ve zaman yönetimi |
| [`CRTeamer_LabMethodology_YBSERIN.html`](CRTeamer_LabMethodology_YBSERIN.html) | Offline HTML cheat sheet (YBSERIN formatında) |
| [`advanced-setup/`](advanced-setup/) | Kurulum script'leri (WinServer, Win11, Kali, payload kaynakları) |
| [`build/`](build/) | Tek komutluk VirtualBox build katmanı (Windows ISO unattended + Kali imaj klonu + provisioning) |

## 3. Hızlı Başlangıç

### Snapshot'lar (VirtualBox Manager)
- Kali: `advanced-lab-v4` (final; araç erişimi dahil)
- WinServer25: `advanced-lab-v3`
- Win11: `advanced-lab-v5`

Geri dönmek için VM'ler kapalı olmalı. Temiz başlangıç: üç VM'i snapshot'a geri al → başlat → Win11'de `LAB\test.user / Password123!`.

### Lab servisleri
- Staging: `http://files.lab.local/` ve `http://files.lab.local/tools/`
- Portal: `http://portal.lab.local/`
- C2 redirector: `c2.lab.local:443` → Sliver `127.0.0.1:8443`
- ADCS Web Enrollment: `http://10.0.2.4/certsrv/` (401 NTLM)
- JEA: `JEA-Helpdesk` (WinServer25)

### Sağlık kontrolü (Kali)
```bash
sudo bash advanced-setup/kali/48-healthcheck.sh
```

## 4. Sınav Pratiği Uyarısı

Sınavda AI kullanılmıyor. Bu yüzden:
1. `06-senaryo-kitapcigi.md`'deki senaryoyu 5 saatlik süreyle, sadece `test.user` bilgisiyle oyna.
2. Çözümlere (`05-...`) ancak kendi başına takıldıktan sonra bak.
3. Her koşudan sonra `07-metodoloji.md`'yi ve cheat sheet'i güncelle.

## 5. VM İmajları, Yeniden Üretim ve Spoiler Notu

- Bu repo **public portfolio** amaçlıdır: senaryo, metodoloji, kurulum script'leri, çözüm walkthrough'u ve offline cheat sheet'i içerir.
- **VM diskleri ve snapshot'lar repoda yoktur:** Kali ~31 GB, WinServer25 ~27+ GB, Win11 ~34 GB boyutlarındadır; GitHub dosya/repolimitleri ve pratiklik nedeniyle uygun değildir. Tam çalışan labı indirmek isteyenler için VM'lerin OVA/VDI yedeği harici bir bulut/drive'da paylaşılmalıdır (GitHub Releases tek dosya 2 GB sınırına takılır).
- `advanced-setup/` script'leri, Windows Server 2025 Eval + Windows 11 Pro + Kali kurulu VM'ler üzerine uygulanan **post-install yapılandırma** adımlarıdır. Sıfırdan kurulum için `build/` klasöründeki tek komutluk VirtualBox build katmanı kullanılabilir: Windows Server 2025 Eval ve Windows 11 Pro ISO'ları `VBoxManage unattended install` ile kurulur, Kali için resmi Kali VirtualBox imajının VDI dosyası klonlanır (`-KaliVdi`; `-KaliIso` deneysel). Ayrıntı, komutlar ve test durumu için [`build/README.md`](build/README.md). Build katmanı beta durumundadır (PowerShell sözdizimi, DryRun ve ISO detect doğrulandı; tam sıfırdan build bu repoda uçtan uca çalıştırılmadı).
- **Spoiler:** `05-cozum-anahtari-ve-walkthrough.md` tüm çözümleri ve flag değerlerini içerir. Labı kendin çözmek istiyorsan önce sadece `06-senaryo-kitapcigi.md`, `07-metodoloji.md` ve `CRTeamer_LabMethodology_YBSERIN.html` dosyalarını kullan; çözüme ancak takıldığında bak.
- Tüm kimlik bilgileri yalnızca bu izole eğitim lab'ı içindir; gerçek sistemlerde kullanılmaz.

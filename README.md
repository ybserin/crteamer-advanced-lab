# CRTeamer Advanced Lab

VirtualBox üzerinde kurduğum Active Directory ve Windows red team labı. Üç sanal makine var: Kali, Windows Server 2025 ve Windows 11. Lab, CRTeamer sınavına hazırlanırken pratik yapmak için tasarlandı.

VM diskleri ve snapshot'lar repoda yok. Boyutları çok büyük, ayrıca GitHub'a koymak pratik değil. Burada kurulum scriptleri, yapılandırma notları, senaryo, çözümler ve cheat sheet bulunuyor. VM'ler kendi makinende kalıyor.

Bu çalışma bağımsız bir eğitim labı. CRTeamer veya ilgili sertifika kurumuyla bir bağlantısı yok, resmi değil. Üçüncü taraf araçlar, markalar ve işletim sistemi imajları için [NOTICE.md](NOTICE.md) dosyasına bakabilirsin.

## Labda ne var

- Kali `10.0.2.3`, Windows Server 2025 `10.0.2.4` ve `10.10.0.4`, Windows 11 `10.0.2.5` ve `10.10.0.5`.
- İki ağ var: `NAT1` `10.0.2.0/24` ve `LAB-INT` `10.10.0.0/24`. İç ağa sadece Windows 11 üzerinden geçilebiliyor.
- AD tarafında `lab.local` domaini, ACL zinciri, DCSync, Kerberoast, AS-REP, constrained delegation, RBCD, ADCS ESC1/ESC15, HTTP üzerinden Web Enrollment ile ESC8 ve JEA var.
- Windows 11'de SRP, Defender, LSA Protection ve birkaç farklı yetki yükseltme yolu bulunuyor: zayıf servisler, SYSTEM görevleri, DLL hijack ve token ayrıcalıkları.
- Sliver C2, Nginx SNI redirector, staging web sunucusu, portal ve Chisel SOCKS pivotu kurulu.
- Senaryo dört flag üzerine kurulu: ilk erişim, yerel SYSTEM, domain admin ve iç segment.

## Dosyalar

| Dosya | İçerik |
|---|---|
| [00-lab-envanteri-ve-kurulum.md](00-lab-envanteri-ve-kurulum.md) | İlk kurulum günlüğü ve lab envanteri |
| [01-lab-devam-durumu.md](01-lab-devam-durumu.md) | Kurulumun ara durumu ve yarım kalan işler |
| [02-lab-arastirma-ve-calisma-plani.md](02-lab-arastirma-ve-calisma-plani.md) | Harici lab araştırması ve çalışma planı |
| [03-ucretsiz-ogrenci-plani.md](03-ucretsiz-ogrenci-plani.md) | Ücretsiz kaynaklarla çalışma planı |
| [04-advanced-lab-kurulumu.md](04-advanced-lab-kurulumu.md) | Advanced lab kurulumu ve doğrulama notları |
| [05-cozum-anahtari-ve-walkthrough.md](05-cozum-anahtari-ve-walkthrough.md) | Çözüm anahtarı ve adım adım walkthrough |
| [06-senaryo-kitapcigi.md](06-senaryo-kitapcigi.md) | 5 saatlik sınav provası |
| [07-metodoloji.md](07-metodoloji.md) | Çalışma düzeni ve zaman yönetimi |
| [CRTeamer_LabMethodology_YBSERIN.html](CRTeamer_LabMethodology_YBSERIN.html) | Offline HTML cheat sheet |
| [advanced-setup/](advanced-setup/) | Kurulum ve yapılandırma scriptleri |
| [build/](build/) | VirtualBox kurulumunu baştan yapan build scriptleri |

`05-cozum-anahtari-ve-walkthrough.md` bütün çözümleri ve flag değerlerini içeriyor. Labı kendin çözmek istiyorsan önce sadece senaryo, metodoloji ve cheat sheet'e bak. Çözümlere takıldıktan sonra dön.

## Hızlı başlangıç

Snapshot'lar:

- Kali: `advanced-lab-v4`
- WinServer25: `advanced-lab-v3`
- Win11: `advanced-lab-v5`

Snapshot'a dönmek için VM'ler kapalı olmalı. Üçünü geri al, sonra başlat. Win11'de `LAB\test.user` ve `Password123!` ile giriş yapabilirsin.

Servisler:

- Staging: `http://files.lab.local/` ve `http://files.lab.local/tools/`
- Portal: `http://portal.lab.local/`
- C2 redirector: `c2.lab.local:443`, arkada Sliver `127.0.0.1:8443` dinliyor
- ADCS Web Enrollment: `http://10.0.2.4/certsrv/`, HTTP üzerinden 401 NTLM dönüyor
- JEA endpoint: `JEA-Helpdesk`, DC üzerinde

Kali'de sağlık kontrolü:

```bash
sudo bash advanced-setup/kali/48-healthcheck.sh
```

## Sınav provası

Sınavda AI kullanılmıyor. O yüzden burada da kullanmadan çalış:

1. `06-senaryo-kitapcigi.md` senaryosunu 5 saatlik süreyle oyna. Başlangıç bilgisi sadece `test.user`.
2. Çözümlere gerçekten takıldıktan sonra bak.
3. Her koşudan sonra `07-metodoloji.md` ve cheat sheet'i güncelle.

## VM imajları ve yeniden kurulum

Kali yaklaşık 31 GB, WinServer25 27 GB civarı, Win11 de 34 GB civarı. Disk ve snapshot'ları repoya koymadım. Tam çalışan bir kopya gerekiyorsa OVA/VDI yedeğini ayrı bir bulut deposunda tutmak daha mantıklı; GitHub Releases tek dosyada 2 GB sınırına takılıyor.

`advanced-setup/` içindeki scriptler kurulu VM'lerin üzerine uygulanacak değişiklikleri içeriyor. Sıfırdan kurulum için `build/` klasörüne bak. Orada Windows Server 2025 Eval ve Windows 11 Pro ISO'larını `VBoxManage unattended install` ile kuran, Kali'yi resmi Kali VirtualBox imajının VDI dosyasından klonlayan bir build scripti var. Ayrıntılar ve parametreler [build/README.md](build/README.md) dosyasında. Build katmanı beta durumunda: scriptlerin sözdizimi, dry-run ve ISO algılama çalışıyor, gerçek sıfırdan kurulumu uçtan uca denemedim.

Lab hesapları ve parolaları sadece bu izole ortam için. Gerçek bir sistemde aynı parolaları kullanma.

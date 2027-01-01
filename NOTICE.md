# NOTICE — Üçüncü Taraf Bildirimleri ve Kapsam

## Bu depodaki özgün içerik

Bu repodaki senaryo (`06-senaryo-kitapcigi.md`), metodoloji (`07-metodoloji.md`), çözüm anahtarı/walkthrough (`05-cozum-anahtari-ve-walkthrough.md`), HTML cheat sheet, kurulum/build script'leri, lab yapılandırması ve flag değerleri bu lab için özgün olarak üretilmiştir. Bu özgün içerik kök dizindeki MIT lisansı (`LICENSE`, Copyright (c) 2027 ybserin) ile sunulur.

## Resmi olmayan çalışma ve markalar

- Bu depo bağımsız bir eğitim labıdır; **CRTeamer** veya ilgili sertifika kurumuyla bağlantılı, onun tarafından desteklenen ya da onaylanan resmi bir kaynak değildir.
- "CRTeamer" adı yalnızca labın hangi sertifikaya hazırlık amacı taşıdığını açıklamak için kullanılmıştır. Depoda CRTeamer logosu, resmi sınav sorusu, cevap anahtarı, kurs slaytı veya resmi doküman kopyası bulunmaz.
- Microsoft, Windows, Windows Server, Active Directory, Kali Linux, VirtualBox, Sliver ve diğer ürün/araç adları kendi sahiplerinin ticari markalarıdır; burada yalnızca tanımlayıcı biçimde kullanılmıştır.

## İşletim sistemleri ve üçüncü taraf araçlar

- Windows Server 2025 Evaluation ve Windows 11 ISO'ları bu repoda bulunmaz. `build/` script'leri kullanıcının resmi kaynaklardan kendi indirdiği ISO dosyalarını kullanır. ISO'lar ve kurulu Windows VM'leri, Microsoft'un ilgili değerlendirme/lisans koşullarına tabidir.
- Kali Linux resmi VirtualBox imajı bu repoda bulunmaz; `-KaliVdi` seçeneği kullanıcının kendi makinesindeki imajı yerel olarak klonlar. Kali markası ve imajdaki paketlerin lisansları kendi kaynaklarında düzenlenir.
- Rubeus, SharpHound, Seatbelt, Certify, PowerView, mimikatz, chisel, PrintSpoofer, SharpUp, Sliver ve benzeri araçlar bu depoda binary olarak dağıtılmaz; kurulum script'leri bunları ilgili projelerin resmi indirme adreslerinden alır. Her aracın lisansı kendi projesine aittir.
- `build/provision/srp-gpo.zip`, bu lab ortamında `Backup-GPO` ile dışa aktarılmış kendi `SRP-Workstations` GPO yedeğidir; üçüncü taraf verisi veya resmi sınav içeriği barındırmaz.
- `advanced-setup/initial-access/` altındaki HTA/LNK dosyaları lab içi benign marker'lardır ve bu lab için üretilmiştir.

## MIT lisansının kapsamı

Kök dizindeki MIT lisansı yalnızca bu depodaki özgün doküman ve script'leri kapsar. Üçüncü taraf ticari markalar, işletim sistemi imajları, ISO'lar, araç binary'leri veya harici servisler MIT lisansı kapsamında değildir; bunlar kendi sahiplerinin lisans ve kullanım koşullarına tabidir.

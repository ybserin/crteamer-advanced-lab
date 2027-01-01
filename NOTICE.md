# NOTICE

Bu dosya repodaki içeriğin kimlere ait olduğunu ve hangi lisanslara tabi olduğunu anlatıyor.

## Repodaki özgün içerik

Senaryo, metodoloji, çözüm anahtarı, HTML cheat sheet, kurulum ve build scriptleri, flag değerleri ve lab yapılandırması bu lab için ayrı ayrı yazıldı. Bu içerik kök dizindeki MIT lisansıyla sunuluyor. Telif satırı `LICENSE` dosyasında: Copyright 2027 ybserin.

## CRTeamer adı

Bu repo bağımsız bir eğitim labı. CRTeamer veya ilgili sertifika kurumuyla bağlantılı değil, onlar tarafından onaylanmadı. "CRTeamer" adı sadece labın hangi sertifikaya hazırlık için olduğunu söylemek amacıyla geçiyor.

Repoda CRTeamer logosu, resmi sınav sorusu, cevap anahtarı, kurs slaytı veya resmi doküman kopyası yok. Microsoft, Windows, Windows Server, Active Directory, Kali Linux, VirtualBox, Sliver ve diğer ürün adları kendi sahiplerinin markası. Burada sadece hangi üründen bahsedildiğini anlatmak için kullanılıyorlar.

## İşletim sistemleri ve araçlar

Windows Server 2025 Evaluation ve Windows 11 ISO'ları repoda yok. `build/` scriptleri kullanıcının kendi indirdiği ISO'ları kullanıyor. ISO'lar ve kurulu Windows VM'leri Microsoft'un değerlendirme ve lisans şartlarına tabi.

Kali Linux'un resmi VirtualBox imajı da repoda yok. `-KaliVdi` seçeneği kullanıcının kendi makinesindeki imajı klonluyor. Kali markası ve imajdaki paketlerin lisansları kendi kaynaklarında düzenleniyor.

Rubeus, SharpHound, Seatbelt, Certify, PowerView, mimikatz, chisel, PrintSpoofer, SharpUp, Sliver gibi araçlar repoda binary olarak durmuyor. Kurulum scriptleri bunları ilgili projelerin resmi indirme adreslerinden çekiyor. Her aracın lisansı kendi projesine ait.

`build/provision/srp-gpo.zip` bu labda `Backup-GPO` ile aldığım `SRP-Workstations` yedeği. İçinde üçüncü taraf verisi veya sınav içeriği yok.

`advanced-setup/initial-access/` altındaki HTA ve LNK dosyaları sadece lab içinde kullanılan zararsız marker dosyaları.

## MIT lisansı neyi kapsıyor

MIT lisansı bu repodaki özgün doküman ve scriptler için geçerli. Üçüncü taraf markalar, işletim sistemi imajları, ISO'lar, araç binary'leri ve harici servisler bu lisansın dışında. Onlar kendi sahiplerinin şartlarına tabi.

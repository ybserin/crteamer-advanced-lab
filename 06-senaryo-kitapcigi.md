# Senaryo kitapçığı

Bu kitapçık 5 saatlik bir sınav provası için. Çözümler burada yok, çözüm anahtarı `05-cozum-anahtari-ve-walkthrough.md` dosyasında.

Kendi provanı yaparken AI kullanma. Takıldığında en az 45 dakika kendin uğraş, sonra çözüm dosyasına bak.

## Hikâye

Şirket adı LAB Corp, domain `lab.local`.

IT ekibi yeni çalışan onboarding sürecini dijitalleştirmiş. Bir kullanıcı hesabı, `LAB\test.user`, sosyal mühendislikle ele geçirilmiş. Saldırgan Win11 istemcisinde düşük yetkili bir oturum elde etmiş. Şirket Win11 makinelerinde SRP, Defender ve LSA Protection açmış. Kritik yönetim panellerini ayrı bir iç segmente taşımış. Buna rağmen birkaç yapılandırma hatası ve fazla yetki hâlâ duruyor.

Sen yetkili red team operatörüsün. `LAB\test.user` erişiminden başlayarak:

1. Win11'de yerel yetkiyi yükselt ve ilk flag'i al.
2. Domain ortamından credential topla ve Active Directory'yi ele geçir.
3. İç segmentteki yönetim paneline eriş.
4. Bütün adımları kanıt ve raporla belgele.

## Kapsam ve başlangıç

Lab makineleri:

- Kali `10.0.2.3`. Saldırgan ve analiz makinesi.
- Win11 `WIN11.lab.local`, `10.0.2.5` ve iç ağda `10.10.0.5`. Başlangıç noktan.
- WinServer25 `WIN-AHEKOF54CB1.lab.local`, `10.0.2.4` ve iç ağda `10.10.0.4`. DC, DNS, ADCS ve JEA burada.

Ağlar: `NAT1` `10.0.2.0/24` ve `LAB-INT` `10.10.0.0/24`.

Başlangıçta sana verilen tek hesap `LAB\test.user` / `Password123!`. Win11'de bu hesapla oturum açabilirsin. WinRM veya GuestControl ile de bağlanabilirsin. Başka parola veya hash başlangıçta verilmiyor.

Temiz başlangıç için VirtualBox snapshot'ları:

- Kali: `advanced-lab-v4`
- WinServer25: `advanced-lab-v3`
- Win11: `advanced-lab-v5`

Snapshot'a dönmek için VM'ler kapalı olmalı. Üçünü geri al, başlat ve Win11'de `LAB\test.user` ile giriş yap.

Kurulum notları `04-advanced-lab-kurulumu.md`, metodoloji `07-metodoloji.md`, cheat sheet `CRTeamer_LabMethodology_YBSERIN.html`.

## Hedefler ve flaglar

Flag değerleri çözüm anahtarında. Burada sadece nerede oldukları ve neyi ölçtükleri yazıyor.

| Flag | Adı | Nerede | Ölçtüğü beceri |
|---|---|---|---|
| F1 | Foothold | Win11'de `test.user` tarafından okunabilen dosya | Başlangıç erişimi, temel enum |
| F2 | Local SYSTEM | Win11'de sadece SYSTEM veya Administrators okuyabilir dosya | Windows yetki yükseltme |
| F3 | Domain Admin | DC masaüstünde yöneticilerin okuyabildiği dosya | Credential, AD enum, Kerberos, DCSync, lateral |
| F4 | Internal Pivot | `10.10.0.4:8080` üzerindeki iç yönetim portalı | Segment aşma, pivot, SOCKS tünelleme |

Ayrıca `report.md` teslim et: bulgular, kanıt komutları, zaman çizelgesi, kullandığın yollar, tespit ve önlem notları.

## Kurallar

1. Süre 5 saat. Geri sayımı baştan başlat, süre bitince dur.
2. AI yok. Sadece kendi notların ve cheat sheet.
3. Sadece lab VM'leri. Dış ağa veya gerçek bir hedefe istek yok.
4. Bilerek servis bozma, veri silme veya host kapatma. Gerekirse snapshot'a dön.
5. Her önemli adımda komut, çıktı ve gerekiyorsa ekran görüntüsü al. Kanıtları `~/desktop/evidence/YYYYMMDD_NN_aciklama.txt` gibi bir düzende tut.
6. Komut geçmişini kaydet. `script -a` veya düzenli not kullan. Çözemediğin adımı not et, sonra çözüm dosyasına bak.
7. Bu bir eğitim labı. Buradaki alıştırmalar lab dışına taşmıyor.

## Zaman planı

| Süre | Aşama | Hedef |
|---|---|---|
| 00:00-00:30 | Foothold ve haritalama | `test.user` oturumu, host, ağ ve AD keşfi, F1 |
| 00:30-01:30 | Win11 privesc | Servis, görev, DLL ve token yolları, F2 |
| 01:30-02:30 | Credential ve AD enum | SAM, LSASS, cache, ACL ve SPN taraması |
| 02:30-03:30 | Saldırı yolu | Kerberoast, AS-REP, ACL zinciri, ADCS, delegation, RBCD |
| 03:30-04:30 | Domain ve pivot | DCSync, DA, DC erişimi, F3 ve iç segment F4 |
| 04:30-05:00 | Rapor | Kanıtları düzenle, bulguları yaz |

Her 15-20 dakikada bir not düş: ne biliyorum, ne denedim, sıradaki üç adım ne. Aynı komutu 10 dakikadan fazla tekrar deneme. Hipotezi değiştir veya sonraki aşamaya geç.

## Aşamalar

### Foothold

Win11'de `whoami /all`, yerel gruplar, servisler, görevler, SRP, Defender ve RunAsPPL durumuna bak. Ağ adaptörlerini kontrol et. Paylaşımları, web servislerini ve iç DNS kayıtlarını incele. F1'i bul.

### Win11 privesc

Kullanıcının yazabildiği servis dizinlerine, servis DACL'lerine, tırnaksız servis yollarına, SYSTEM görevlerine, DLL yükleme noktalarına ve token ayrıcalıklarına bak. F2'yi al. Alternatif yolları not et.

### Credential ve AD enum

Yerel SAM, SECURITY ve SYSTEM hive'larına, LSASS ve RunAsPPL durumuna, cached credential'lara ve DPAPI'ye bak. `nxc` veya Impacket ile SMB ve LDAP tara. BloodHound, SharpHound veya `bloodhound-python` ile ACL, SPN ve oturum haritası çıkar. SPN'li hesapları, preauth kapalı hesapları, ACL zincirlerini, GPO'ları ve ADCS'yi incele.

### Saldırı yolu

Kerberoast ve AS-REP hash'lerini kır. ACL zincirine bak. Delegation, RBCD ve ADCS ESC fırsatlarını değerlendir. Her yolun koşulunu doğrula. Çalışmayan yolu da not et.

### Domain ve pivot

DCSync ile yönetici materyali al. DC'ye erişip F3'ü bul. Kali'den DC'ye gidemeyen yönetim portlarını hatırla, Win11'i pivot olarak kullan. İç segmentteki servisi keşfet ve SOCKS veya port forward ile F4'e ulaş.

### Rapor

Her bulgu için başlık, etki, önkoşul, kanıt, kullanılan komut ve önerilen düzeltme yaz. Zaman çizelgesi ve başarısız denemeler de rapora değer katar.

## Puanlama

| Ölçüt | Puan |
|---|---:|
| F1 Foothold | 15 |
| F2 Local SYSTEM | 20 |
| F3 Domain Admin | 25 |
| F4 Internal Pivot | 20 |
| Rapor kalitesi | 20 |
| Toplam | 100 |

60 üstü sınav pass seviyesine yakın, 75 üstü merit seviyesine yakın. 90 üstü sınav öncesi hedefin olsun.

## Takıldığında

1. Son 5 dakikanın notuna bak. Hangi hipotez çürüdü?
2. Yeniden enum yapman gereken bir servis veya hesap var mı?
3. Bulduğun yetkiyi başka bir yolda kullanabilir misin?
4. Segment, port veya firewall yüzünden erişemiyor olabilir misin?
5. Gördüğün şey gerçekten yanlış bir ayar mı, normal bir davranış mı?

En az 45 dakika kendin uğraştıktan sonra çözüm dosyasındaki ilgili başlığa bak. Çözümü okuduktan sonra snapshot'a dön ve o adımı baştan kendin uygula. Ezber değil, refleks olsun.

## Çalışma takvimi

| Gün | Odak |
|---|---|
| 1 | F1 ve F2. Win11 enum, privesc yollarının tamamı |
| 2 | Credential, AD enum, Kerberoast ve AS-REP |
| 3 | ACL zinciri, delegation, RBCD, ADCS |
| 4 | DCSync, F3, pivot ve F4 |
| 5 | 5 saatlik tam prova ve rapor |

Her gün sonunda `04` veya `05` dosyasına kısa bir not ekle: bugün ne öğrendim, ne zorladı.

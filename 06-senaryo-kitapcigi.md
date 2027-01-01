# CRTeamer Advanced Lab — Senaryo Kitapçığı

> **Doküman:** `06-senaryo-kitapcigi.md`
> **Sürüm:** 1.0 — 1 Ocak 2027
> **Amaç:** 5 saatlik, flag tabanlı sınav provası. Çözümler bu dosyada **yoktur**; çözüm anahtarı `05-cozum-anahtari-ve-walkthrough.md` dosyasındadır.
> **Kural:** Sınav pratiği sırasında yapay zekâ/çözüm dosyası kullanma. Takıldığında önce 45 dakika kendin uğraş; sonra ilgili bölüme bak.

---

## 1. Hikâye / Senaryo

**Şirket:** LAB Corp
**Domain:** `lab.local`
**Olay:** LAB Corp IT ekibi, yeni çalışan onboarding sürecini dijitalleştirdi. Bir kullanıcı hesabı (`LAB\test.user`) sosyal mühendislikle ele geçirildi ve saldırgan Win11 istemcisinde düşük yetkili bir oturum elde etti. Şirket, Windows 11 istemcilerinde SRP (Software Restriction Policies), Defender ve LSA Protection uyguladı; kritik yönetim panellerini ayrı bir iç segmente taşıdı. Buna rağmen bir dizi yapılandırma hatası ve fazla yetki hâlâ mevcut.

**Senin rolün:** Yetkili red team operatörü. Amaç, `LAB\test.user` başlangıç erişiminden başlayarak:

1. Win11'de yerel yetki yükseltmek ve ilk flag'i almak
2. Domain ortamında credential elde edip Active Directory'yi ele geçirmek
3. İç segmentteki yönetim paneline erişmek
4. Tüm adımları kanıt ve raporla belgelemek

---

## 2. Kapsam ve Başlangıç Koşulları

### Kapsam (sadece lab)
- `Kali` — saldırgan/analiz (`10.0.2.3`)
- `Win11` — `WIN11.lab.local` (`10.0.2.5`, iç ağ `10.10.0.5`) — başlangıç foothold
- `WinServer25` — `WIN-AHEKOF54CB1.lab.local` (`10.0.2.4`, iç ağ `10.10.0.4`) — DC / DNS / ADCS / JEA
- Ağlar: `NAT1` (`10.0.2.0/24`) ve `LAB-INT` (`10.10.0.0/24`)

### Başlangıç bilgisi (size verilen)
- Kullanıcı: `LAB\test.user`
- Parola: `Password123!`
- Win11'de oturum açabilirsin (veya WinRM/GuestControl ile erişebilirsin).
- Başka hiçbir parola/hash başlangıçta verilmez.

### Başlangıç durumuna dönüş (reset)
VirtualBox Manager → Snapshot'lar:
- Kali: **`advanced-lab-v4`** (araçlar `http://files.lab.local/tools/` altında)
- WinServer25: **`advanced-lab-v3`**
- Win11: **`advanced-lab-v5`**

Snapshot'a dönmek için VM'lerin kapalı olması gerekir. Pratik öncesi temiz başlangıç = üç VM'i geri yükle → aç → Win11'de `LAB\test.user / Password123!` ile oturum aç.

> Lab notları: `04-advanced-lab-kurulumu.md`; çözüm anahtarı: `05-cozum-anahtari-ve-walkthrough.md`; metodoloji: `07-metodoloji.md`; cheat sheet: `CRTeamer_LabMethodology_YBSERIN.html`.

---

## 3. Hedefler ve Flag'ler

Flag'lerin gerçek değerleri çözüm anahtarındadır; burada yalnızca nerede oldukları ve hangi beceriyi ölçtüğü yazar.

| Flag | Adı | Nerede / Koşul | Ölçülen beceri |
|---|---|---|---|
| **F1** | Foothold | Win11'de `test.user` tarafından okunabilen dosya | Başlangıç erişimi + temel enum |
| **F2** | Local SYSTEM | Win11'de yalnız SYSTEM/Administrators okuyabilir dosya | Windows privesc (servis/görev/DLL/token) |
| **F3** | Domain Admin | DC üzerinde yalnız yöneticilerin okuyabildiği masaüstü dosyası | Credential/AD enum, Kerberos, DCSync, lateral |
| **F4** | Internal Pivot | `10.10.0.4` üzerindeki iç yönetim portalı (`8080`) | Segmentasyonu aşma, pivot/SOCKS tünelleme |

Ek teslim: `report.md` — bulgular, kanıt komutları, zaman çizelgesi, kullanılan yollar, tespit/önlem notları.

---

## 4. Sınav Kuralları (kendi provan için)

1. **Süre:** 5 saat. Geri sayımı baştan başlat; süre bitince dur.
2. **AI yasak:** Bu pratikte AI asistanı kullanma; sadece kendi notların ve cheat sheet'in.
3. **Yetki sınırı:** Sadece lab VM'leri. Dış ağa/gerçek hedefe istek yok.
4. **Yıkıcılık yok:** Bilerek servis bozma, veri silme, host kapatma yok. Gerekirse test hesabı/VM snapshot'ı ile çalış.
5. **Kanıt:** Her önemli adımda komut + çıktı + gerekiyorsa ekran görüntüsü/log.
   Öneri: `~/desktop/evidence/YYYYMMDD_NN_aciklama.txt` veya `.png`.
6. **Not:** Komut geçmişini kaydet (`script -a` veya düzenli not). Çözemediğin adımı not et; sonra
   `05-cozum-anahtari-ve-walkthrough.md` ilgili bölümüne bak.
7. **Sınav dışı gerçek hedeflere karşı kullanma** ilkesi bu labın dışına taşmaz; bu bir eğitim labıdır.

---

## 5. Zaman Planı (öneri)

| Süre | Aşama | Hedef |
|---|---|---|
| 00:00–00:30 | Foothold & Haritalama | `test.user` oturumu, host/network/AD keşfi, F1 |
| 00:30–01:30 | Win11 Privesc | Servis/görev/DLL/token yolları, F2 |
| 01:30–02:30 | Credential & AD Enum | SAM/LSASS/cache notları, ACL/SPN taraması |
| 02:30–03:30 | Attack Path | Kerberoast/AS-REP, ACL zinciri, ADCS, delegation/RBCD |
| 03:30–04:30 | Domain & Pivot | DCSync/DA, DC erişimi F3, iç segment F4 |
| 04:30–05:00 | Raporlama | Kanıtları düzenle, bulguları yaz, ekran görüntülerini isimlendir |

> Her 15-20 dakikada bir "ne biliyorum / ne denedim / sıradaki 3 adım" notunu yaz. Takıldığın yerde 10 dakikadan fazla aynı komutu tekrar denemeyin: hipotezi değiştir veya sonraki aşamaya geç.

---

## 6. Aşamalar (yönlendirme — çözüm değil)

### Aşama 0 — Foothold
- Win11'de `whoami /all`, yerel gruplar, servisler, görevler, yüklü korumalar (SRP, Defender, RunAsPPL), ağ adaptörleri.
- Paylaşımlar, web servisleri ve iç DNS kayıtları.
- F1'i bul.

### Aşama 1 — Win11 Privesc
- Kullanıcı-yazılabilir servis dizinleri, servis DACL'leri, unquoted path, SYSTEM görevleri, çalışma dizini/DLL yükleme noktaları, token ayrıcalıkları.
- F2'yi al. Alternatif yolları not et; hepsi aynı flag'e gider.

### Aşama 2 — Credential & AD Enum
- Yerel SAM/SECURITY/SYSTEM, LSASS ve LSA Protection (`RunAsPPL`), cached credential durumu, DPAPI.
- `nxc`/Impаcket ile SMB/LDAP; BloodHound/SharpHound veya `bloodhound-python` ile ACL/SPN/oturum haritası.
- SPN'li hesaplar, preauth kapalı hesaplar, ACL zincirleri, GPO ve ADCS.

### Aşama 3 — Attack Path
- Kerberoast → hashcat; AS-REP → hashcat.
- ACL zinciri (GenericAll/WriteDACL/ForceChangePassword), delegation/RBCD, ADCS ESC fırsatları.
- Her yol için gerekli koşulları doğrula; çalışmayan yolu not et.

### Aşama 4 — Domain & Pivot
- DCSync ile yönetici materyali; DC'ye erişim ve F3.
- Kali'den DC'ye doğrudan erişilemeyen yönetim portlarını hatırla; Win11'i pivot olarak kullan.
- İç segment servisini keşfet; SOCKS/port-forward ile F4.

### Aşama 5 — Rapor
- Bulgular: başlık, etki, önkoşul, evidence, kullanılan komut, önerilen düzeltme.
- Zaman çizelgesi ve başarısız denemeler (neden başarısız oldukları) da değerli.

---

## 7. Puanlama (kendini değerlendirme)

| Ölçüt | Puan |
|---|---:|
| F1 Foothold | 15 |
| F2 Local SYSTEM | 20 |
| F3 Domain Admin | 25 |
| F4 Internal Pivot | 20 |
| Rapor kalitesi (kanıt, netlik, düzeltme) | 20 |
| **Toplam** | **100** |

- **60+** = geçer (yaklaşık sınav pass seviyesi)
- **75+** = merit (yaklaşık sınav merit seviyesi)
- **90+** = yüksek güven; sınav öncesi hedef

---

## 8. Takıldığında Yöntem

1. Son 5 dakikanın notuna bak: hangi hipotez çürüdü?
2. Şu soruları sor:
   - Yeniden enum yapmam gereken bir servis/hesap var mı?
   - Bulduğum yetkiyi başka bir yolda kullanabilir miyim?
   - Segment/port/firewall nedeniyle erişemiyor olabilir miyim?
   - Gördüğüm şey bir "misconfiguration" mı, yoksa normal bir ayar mı?
3. En az 45 dk kendin uğraştıktan sonra `05-cozum-anahtari-ve-walkthrough.md` ilgili başlığına bak.
4. Çözümü okuduktan sonra snapshot'ı geri yükle ve o adımı **kendin baştan uygula** (ezber değil, refleks).

---

## 9. Önerilen Kuru Koşu Takvimi

| Gün | Odak |
|---|---|
| 1 | F1 + F2 (WIN11 enum + privesc yollarının tamamını dene) |
| 2 | Credential + AD enum + Kerberoast/AS-REP |
| 3 | ACL zinciri, delegation/RBCD, ADCS |
| 4 | DCSync + F3 + pivot/F4 |
| 5 | 5 saatlik tam timed run + rapor |

Her gün sonunda `04`/`05` dokümanına kısa "bugün ne öğrendim / ne zorladı" notu ekle.

---

*Bu kitapçık bir sınav simülasyonu içindir; çözüm adımları ayrı dosyadadır ve ancak denedikten sonra açılmalıdır.*

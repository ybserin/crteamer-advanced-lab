# CRTeamer Lab — Çalışma Metodolojisi (v1)

> `06-senaryo-kitapcigi.md` ile birlikte kullanılır. Amaç, sınavda AI olmadan uygulayacağın **tekrarlanabilir, kanıta dayalı** bir çalışma düzenini oturtmak. Bu doküman yaşayan bir dokümandır; her kuru koşudan sonra güncellenir.

---

## 1. Temel İlkeler

1. **Önce görünürlük, sonra aksiyon:** Bir yetkiyi kullanmadan önce hedef hakkında yeterli veri topla.
2. **Küçük hipotezler, hızlı doğrulama:** Tek bir değişkeni test et; çalışmazsa hipotezi değiştir.
3. **Kanıt zorunlu:** Her bulgu; komut + çıktı + dosya yolu/ekran görüntüsü + etki ile kaydedilir.
4. **En az yetki:** Sadece gereken kadar değişiklik yap; test hesapları/lab snapshot'ı kullan.
5. **Geri alınabilirlik:** Her büyük değişiklik öncesi neyi değiştirdiğini not et; snapshot'ı bilinçli kullan.
6. **AI yok:** Sınav pratiğinde yapay zekâ yok; notların ve bu cheat sheet yeterli olmalı.

---

## 2. Döngü: Observe → Hypothesize → Test → Record

```
OBSERVE  : whoami, enum, servisler, ACL'ler, portlar, loglar
HYPOTHESIS: "X yetkisi Y nesnesi üzerinde; Z yolunu deneyebilirim."
TEST     : Tek komut / tek payload / kontrollü deneme
RECORD   : Komut, çıktı, başarı/başarısızlık, sonraki adım
```

Her döngü 5-15 dk sürmeli. Aynı komutu 3 kez farklı sonuç beklemeden çalıştırma.

---

## 3. 5 Saatlik Sınav İçin Zaman Yönetimi

| Aşama | Süre | Çıkış kriteri |
|---|---:|---|
| Hazırlık & foothold | 30 dk | `test.user` erişimi, ağ/domain haritası, F1 |
| Local privesc | 45 dk | F2 + en az bir alternatif yol notu |
| Credential & AD enum | 45 dk | SPN/AS-REP/ACL/ADCS adayları listesi |
| Attack path | 60 dk | Bir domain escalation yolu doğrulandı |
| Domain & pivot | 45 dk | F3 + F4 |
| Rapor & temizlik | 30 dk | Kanıtlar düzenli, rapor tamam |

Toplam 255 dk; kalan 45 dk tampon. Takıldığın aşamada 15 dk kuralını uygula: 15 dk içinde ilerleme yoksa not al, başka yola geç, sonra geri dön.

---

## 4. Kanıt ve Not Standardı

```
evidence/
  20270101_01_win11_whoami_all.txt
  20270101_02_win11_privesc_attempts.md
  20270101_03_ad_enum_nxc.txt
  20270101_04_kerberoast_hash.txt
  20270101_05_dcsync_proof.txt
  20270101_06_pivot_chisel.png
notes/
  timeline.md          # saat + ne yaptım + sonuç
  failed_paths.md      # denedim, olmadı, nedeni
  findings.md          # bulgu + etki + öneri
```

Not şablonu:
```
[Tarih/Saat] Hedef: ...
Amaç: ... elde etmek
Komut: ...
Çıktı (özet): ...
Sonuç: başarılı / başarısız
Kanıt: evidence/...
Sonraki adım: ...
```

---

## 5. Her Aşamada Sorulacak Sorular

### Foothold
- Hangi kullanıcı/gruplar/yetkiler var? (`whoami /all`, `whoami /priv`)
- Hangi savunmalar açık? (SRP/AppLocker, Defender, LSA Protection, logging)
- Hangi servisler/görevler/klasörler yazılabilir veya zayıf?
- Hangi ağlar ve DNS kayıtları görünüyor? (`ipconfig`, `route print`, `nslookup`)

### Credential / AD
- Hangi kimlik bilgileri elde edilebilir? (SAM, LSASS, cache, DPAPI, tarayıcı, dosyalar)
- SPN var mı? Preauth kapalı hesap var mı?
- Kimin kim üzerinde hangi ACL'si var? (BloodHound/PowerView/deneme)
- Hangi nesnelerin parolası sıfırlanabilir / `WriteDACL` / `GenericWrite`?
- ADCS şablonları ve CA hakları neler?
- Delegation türleri (unconstrained/constrained/RBCD) var mı?

### Lateral / Pivot
- Hangi portlar açık, hangileri firewall/segment ile kapalı?
- Bulunan hash/ticket nerede kullanılabilir? (WinRM, SMB, WMI, RDP)
- Bir host üzerinden diğer ağa geçiş var mı? (dual-homed, route)
- SOCKS/port-forward ile iç erişim test edildi mi?

---

## 6. Karar Ağacı (Kısa)

```
Foothold var
├─ Local yazılabilir servis/görev? → Privesc → SYSTEM → F2 → credential dump
├─ SPN / preauth yok? → Kerberoast/AS-REP → crack → kimlik
├─ ACL / delegation? → hedef nesne → escalation
├─ ADCS hatası? → ESC1/ESC8 → sertifika → TGT/DA
└─ Segment var? → Win11 pivot → Chisel SOCKS → internal F4

Domain yetkisi?
├─ DCSync → Administrator/krbtgt → Golden/PtH → F3
├─ AdminSDHolder / SID history / GPO / DCShadow → persistence
└─ Rapor + temizlik
```

---

## 7. Sınavda Yapılacaklar / Yapılmayacaklar

**Yap:**
- Küçük doğrulamalarla ilerle, çıktıları not et.
- Her aşamada flag/kanıt kontrolü yap.
- Alternatif yolları not et; sınavda tek yol tıkanırsa B planı olsun.
- Süre bitmeden 30 dk rapor için ayır.

**Yapma:**
- Aynı komutu saatlerce tekrar etme, farklı hipotez üret.
- Gereksiz yıkıcı işlem yapma, lab snapshot'ının dışına çıkma.
- Çözüm dosyasına erken bakma (öğrenme kalitesi düşer).
- Kanıtsız "çalıştı" deme; ekran çıktısı kaydet.

---

## 8. Kuru Koşu Sonrası Değerlendirme

Her koşudan sonra yaz:
1. Hangi adımlar akıcı gitti?
2. Hangi adımda 15 dk'dan fazla takıldım? Neden?
3. Hangi komutu yanlış/kontrolsüz kullandım? (zaman kaybı)
4. Cheat sheet'te eksik/yanlış ne vardı? Güncelle.
5. Bir sonraki koşuda ilk 3 hedefim ne?

---

## 9. Araç Haritası (özet)

| Amaç | Araçlar | Lab içi konum |
|---|---|---|
| SMB/LDAP/WinRM enum | `nxc`, `impacket`, `bloodhound-python` | Kali |
| Kerberos | `impacket-GetNPUsers`, `impacket-GetUserSPNs`, `impacket-getST`, `Rubeus` | Kali (`/opt/crteamer/tools/windows`) |
| ADCS | `certipy-ad`, `Certify.exe` | Kali |
| Privesc | `PowerView.ps1`, `Seatbelt.exe`, `SharpUp.exe` | `http://files.lab.local/tools/` |
| Credential | `mimikatz.exe`, `secretsdump` | Kali / tools |
| Pivot | `chisel` | Kali / tools |
| C2 | Sliver (`sliver`, `sliver-server`, tmux `sliver-console`) | Kali |
| Payload | `msfvenom`, `Donut`, `helper.c`, `svc_imp.c` | Kali / `advanced-setup/payloads` |

---

## 10. Notların Bakımı

- Bu dosya `07-metodoloji.md`, senaryo `06-senaryo-kitapcigi.md`, çözümler `05-cozum-anahtari-ve-walkthrough.md`.
- Yeni bir teknik/komut doğrulandıysa cheat sheet'e (`CRTeamer_LabMethodology_YBSERIN.html`) ekle.
- Sınav günü yanında sadece: senaryo özeti + cheat sheet (offline HTML) + boş not şablonu olsun.
- Snapshot'ları ve VM'leri GitHub'a koymuyoruz; sadece bu dokümanlar, script'ler ve cheat sheet repo'da olacak.

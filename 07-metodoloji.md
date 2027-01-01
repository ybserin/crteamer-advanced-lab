# Çalışma metodolojisi

Bu dosya `06-senaryo-kitapcigi.md` ile birlikte kullanılıyor. Amaç sınavda AI olmadan uygulanacak düzenli bir çalışma alışkanlığı oturtmak. Her provadan sonra burasını güncelle.

## Temel kurallar

1. Önce etrafa bak, sonra bir şey değiştir. Bir yetkiyi kullanmadan önce hedef hakkında yeterli bilgi topla.
2. Aynı anda tek değişkeni test et. Çalışmazsa hipotezi değiştir.
3. Her bulguyu komut, çıktı, dosya yolu veya ekran görüntüsü ve etki ile kaydet.
4. Gereğinden fazla değişiklik yapma. Test hesabı veya snapshot kullan.
5. Büyük bir değişiklikten önce neyi değiştirdiğini not et.
6. Sınav pratiğinde AI kullanma. Notların ve cheat sheet yeterli olmalı.

## Çalışma döngüsü

```text
OBSERVE  : whoami, enum, servisler, ACL'ler, portlar, loglar
HYPOTHESIS: "X yetkisi Y nesnesi üzerinde; Z yolunu deneyebilirim."
TEST     : Tek komut, tek payload, kontrollü deneme
RECORD   : Komut, çıktı, sonuç, sonraki adım
```

Her döngü 5-15 dakika sürmeli. Aynı komutu üç kez farklı sonuç beklemeden çalıştırma.

## 5 saatlik sınav için zaman

| Aşama | Süre | Bitirme kriteri |
|---|---:|---|
| Hazırlık ve foothold | 30 dk | `test.user` erişimi, ağ ve domain haritası, F1 |
| Yerel privesc | 45 dk | F2 ve en az bir alternatif yol notu |
| Credential ve AD enum | 45 dk | SPN, AS-REP, ACL ve ADCS adayları listesi |
| Saldırı yolu | 60 dk | Bir domain escalation yolu doğrulandı |
| Domain ve pivot | 45 dk | F3 ve F4 |
| Rapor ve temizlik | 30 dk | Kanıtlar düzenli, rapor tamam |

Toplam 255 dakika, 45 dakika tampon kalıyor. Bir aşamada 15 dakika ilerleyemiyorsan not al, başka yola geç, sonra geri dön.

## Kanıt ve not düzeni

```text
evidence/
  20270101_01_win11_whoami_all.txt
  20270101_02_win11_privesc_attempts.md
  20270101_03_ad_enum_nxc.txt
  20270101_04_kerberoast_hash.txt
  20270101_05_dcsync_proof.txt
  20270101_06_pivot_chisel.png
notes/
  timeline.md
  failed_paths.md
  findings.md
```

Not şablonu:

```text
[Tarih/Saat] Hedef: ...
Amaç: ... elde etmek
Komut: ...
Çıktı özeti: ...
Sonuç: başarılı / başarısız
Kanıt: evidence/...
Sonraki adım: ...
```

`timeline.md` saat ve sonuçları tutar. `failed_paths.md` denediğin ve olmayan yolları nedenleriyle yazar. `findings.md` bulgu, etki ve öneriyi toplar.

## Aşamalara göre sorular

### Foothold

- Hangi kullanıcı, grup ve yetkiler var? `whoami /all` ve `whoami /priv`.
- Hangi savunmalar açık? SRP, AppLocker, Defender, LSA Protection, logging.
- Hangi servis, görev veya klasör yazılabilir ya da zayıf?
- Hangi ağlar ve DNS kayıtları görünüyor? `ipconfig`, `route print`, `nslookup`.

### Credential ve AD

- Hangi kimlik bilgileri alınabilir? SAM, LSASS, cache, DPAPI, tarayıcı, dosyalar.
- SPN var mı? Preauth kapalı hesap var mı?
- Kimin kim üzerinde hangi ACL'si var? BloodHound, PowerView veya elle deneme.
- Hangi nesnenin parolası sıfırlanabilir? Nerede `WriteDACL` veya `GenericWrite` var?
- ADCS şablonları ve CA hakları ne durumda?
- Unconstrained, constrained veya RBCD delegation var mı?

### Lateral ve pivot

- Hangi portlar açık, hangileri firewall veya segment yüzünden kapalı?
- Bulunan hash veya ticket nerede işe yarar? WinRM, SMB, WMI, RDP.
- Bir host üzerinden diğer ağa geçiş var mı? İkinci NIC veya route.
- SOCKS ya da port forward ile iç erişim denendi mi?

## Kısa karar ağacı

```text
Foothold var
├─ Yerel yazılabilir servis veya görev? -> Privesc -> SYSTEM -> F2 -> credential dump
├─ SPN veya preauth yok? -> Kerberoast / AS-REP -> crack -> kimlik
├─ ACL veya delegation? -> hedef nesne -> escalation
├─ ADCS hatası? -> ESC1 / ESC8 -> sertifika -> TGT veya DA
└─ Segment mi var? -> Win11 pivot -> Chisel SOCKS -> iç segment F4

Domain yetkisi var
├─ DCSync -> Administrator / krbtgt -> Golden veya PtH -> F3
├─ AdminSDHolder, SID history, GPO, DCShadow -> persistence
└─ Rapor ve temizlik
```

## Yapılacaklar ve yapılmayacaklar

Yap:

- Küçük doğrulamalarla ilerle ve çıktıları not et.
- Her aşamada flag ve kanıt kontrolü yap.
- Alternatif yolları not et. Tek yol tıkanırsa B planın olsun.
- Süre bitmeden 30 dakika rapor için ayır.

Yapma:

- Aynı komutu saatlerce tekrar etme.
- Gereksiz yıkıcı işlem yapma.
- Çözüm dosyasına erken bakma.
- Kanıtsız "çalıştı" deme.

## Prova sonrası değerlendirme

Her koşudan sonra şunları yaz:

1. Hangi adımlar akıcı gitti?
2. Nerede 15 dakikadan fazla takıldın? Neden?
3. Hangi komutu yanlış veya kontrolsüz kullandın?
4. Cheat sheet'te eksik ya da yanlış ne vardı?
5. Bir sonraki koşuda ilk üç hedefin ne?

## Araç haritası

| Amaç | Araçlar | Lab içindeki yer |
|---|---|---|
| SMB, LDAP, WinRM enum | `nxc`, `impacket`, `bloodhound-python` | Kali |
| Kerberos | `impacket-GetNPUsers`, `impacket-GetUserSPNs`, `impacket-getST`, `Rubeus` | Kali ve `/opt/crteamer/tools/windows` |
| ADCS | `certipy-ad`, `Certify.exe` | Kali |
| Privesc | `PowerView.ps1`, `Seatbelt.exe`, `SharpUp.exe` | `http://files.lab.local/tools/` |
| Credential | `mimikatz.exe`, `secretsdump` | Kali ve tools |
| Pivot | `chisel` | Kali ve tools |
| C2 | Sliver, `sliver-server`, tmux `sliver-console` | Kali |
| Payload | `msfvenom`, Donut, `helper.c`, `svc_imp.c` | Kali ve `advanced-setup/payloads` |

## Notların bakımı

Bu dosya metodoloji, `06-senaryo-kitapcigi.md` senaryo, `05-cozum-anahtari-ve-walkthrough.md` çözümler için. Yeni bir teknik veya komut doğruladıysan cheat sheet'e ekle.

Sınav günü yanında sadece senaryo özeti, offline HTML cheat sheet ve boş not şablonu olsun. Snapshot ve VM'ler GitHub'da yok; burada sadece dokümanlar, scriptler ve cheat sheet var.

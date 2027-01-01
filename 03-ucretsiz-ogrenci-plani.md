# CRTeamer — Ücretsiz / Öğrenci Dostu Çalışma Planı

| | |
|---|---|
| **Amaç** | Minimum bütçeyle CRTeamer syllabus’ını çalışmak |
| **Tarih** | 7 Aralık 2026 |
| **Durum** | Kendi lab büyük ölçüde hazır; ek ücret ödemeden ilerlenebilir |
| **İlgili dosyalar** | `01-lab-devam-durumu.md`, `02-lab-arastirma-ve-calisma-plani.md` |

> Fiyatlar Aralık 2026 itibarıyla; öğrenci indirimleri ve kampanyalar değişebilir. Satın almadan önce resmi sayfadan doğrula.

---

## 1. Kısa Cevap

**Evet, neredeyse tamamen ücretsiz ilerleyebilirsin.** Çünkü:

- Kendi labında DC + Win11 + Kali + AD + SMB + SPN + SRP + DCSync + zayıf servis + ACL zinciri **zaten kurulu**.
- Eksik olan C2/initial access için **Sliver/Havoc ücretsiz**.
- Dışarıda **Attacktive Directory** (TryHackMe) ve **HTB’nin aktif makineleri** ücretsiz.
- GOAD/MINILAB ücretsiz ama ek VM kurulumu istiyor; şimdilik şart değil.

**Para harcamadan bu hafta yapabileceğin plan aşağıda.**

---

## 2. 0 TL Plan — Bu Hafta

### Gün 1 — Ücretsiz guided AD
- **TryHackMe: Attacktive Directory** (ücretsiz oda).
- Amaç: AD enum, SMB/LDAP, Kerbrute, AS-REP, Kerberoast, DCSync, PTH mantığını oturtmak.
- Çıktı: Kendi cheatsheet’ine komutları ekle.

### Gün 2 — Kendi labında AD enumeration + Kerberoast
Kali’den:
```bash
# test.user ile LDAP/SMB enum
nxc smb 10.0.2.4 -u test.user -p 'Password123!' --shares
nxc ldap 10.0.2.4 -u test.user -p 'Password123!' --users --groups

# Kerberoast
GetUserSPNs.py lab.local/test.user:'Password123!' -dc-ip 10.0.2.4 -request
```
Hashcat:
```bash
hashcat -m 13100 hashes.txt /usr/share/wordlists/rockyou.txt --rules-file /usr/share/hashcat/rules/best64.rule
# Summer2026! hedefli wordlist ile de çözülebilir
```
Çıktı: `svc_sql` parolası → DCSync testi (kontrollü).

### Gün 3 — Privesc + credential
- Win11’de `VulnSvc` zayıf ACL’ini kullan: `test.user` → `svc.exe` değiştir → SYSTEM.
- SYSTEM ile LSASS dump; Win11’deki Administrator oturumundan cached DA cred.
- Alternatif: `test.user → helpdesk → svc_sql` ACL zinciri.

### Gün 4 — Ücretsiz C2 + initial access
- Kali’ye **Sliver** kur (ücretsiz):
```bash
curl https://sliver.sh/install | sudo bash
sliver-server
```
- HTTPS listener + Windows payload.
- LabShare üzerinden LNK/ISO/HTA teslimatı; “victim” kullanıcı çalıştırır.
- Amaç: 30 dakikada C2 ayağa kaldırma drill’i.

### Gün 5 — Ücretsiz HTB / TryHackMe
- HTB ücretsiz üyelik: **20 aktif makine**; aktif AD makinelerinden birini seç.
- TryHackMe ücretsiz AD odaları: Attacktive Directory + Red Team Recon/OPSEC/Fundamentals/Intro to Antivirus.
- Amaç: farklı ortamda enum/privesc tekrarı.

### Gün 6 — 5 saatlik timed mock
- Kendi labında: `test.user` → enum → privesc → credential → Kerberoast → DCSync → DA.
- C2’yi sıfırdan kur; 5 saat tut.
- Not: Sınavda AI yok; notlarını offline tut.

### Gün 7 — Review + cheatsheet
- Zayıf konular: ADCS, delegation/RBCD, JEA/CLM, GPO abuse.
- Cheat sheet’e eksik komutları ekle; ekran görüntülerini al.

---

## 3. Ücretsiz Kaynaklar

### Lab / platform
- **TryHackMe Attacktive Directory** — ücretsiz AD odası: https://tryhackme.com/room/attactivedirectory
- **TryHackMe ücretsiz Red Team odaları:** Red Team Recon, Red Team OPSEC, Red Team Fundamentals, Intro to Antivirus.
- **HTB ücretsiz plan:** 20 aktif makine, 80+ challenge, 2 saatlik Pwnbox denemesi: https://www.hackthebox.com/
- **GOAD / GOAD-Light / MINILAB** — ücretsiz, kendi altyapın: https://github.com/Orange-Cyberdefense/GOAD
- **Ludus** — ücretsiz range otomasyonu (Proxmox): https://docs.ludus.cloud/
- **Vulnlab walkthrough’ları / HTB writeup’ları** — ücretsiz okuma.

### C2 / araçlar
- **Sliver** — ücretsiz C2: https://github.com/BishopFox/sliver
- **Havoc** — ücretsiz C2: https://github.com/HavocFramework/Havoc
- **Mythic** — ücretsiz C2: https://github.com/its-a-feature/Mythic
- **BloodHound CE** — ücretsiz: https://github.com/SpecterOps/BloodHound
- **Impacket, NetExec, Rubeus, Mimikatz, Certipy, BloodHound.py** — ücretsiz.

### Okuma / referans
- ADSecurity — https://adsecurity.org/
- Harmj0y — https://www.harmj0y.net/blog/
- ired.team — https://www.ired.team/
- HackTricks — https://book.hacktricks.xyz/
- The Hacker Recipes — https://www.thehacker.recipes/
- SpecterOps — https://posts.specterops.io/
- LOLBAS — https://lolbas-project.github.io/
- PayloadsAllTheThings — https://github.com/swisskyrepo/PayloadsAllTheThings
- MITRE ATT&CK — https://attack.mitre.org/
- IppSec (YouTube) — HTB AD makinelerinin ücretsiz çözümleri.
- The Cyber Mentor (YouTube) — ücretsiz AD/privesc serileri.

---

## 4. Çok Ucuz Seçenekler (öğrenci indirimi)

| Seçenek | Yaklaşık fiyat | Ne alırsın? | Not |
|---|---|---|---|
| **TryHackMe Premium (öğrenci)** | ~$100–107/yıl (~$8.4–9/ay) | Premium odalar, başlangıç path’leri, sınırsız AttackBox | Red Teaming path’i **MAX**’e taşındı; Premium tam kapsamayabilir |
| **TryHackMe MAX** | ~$18–19/ay (yıllık) | Red Teaming path, ileri odalar, cloud lab | Öğrenci indirimi MAX’e uygulanmıyor; 1 ay alıp bitirilebilir |
| **HTB Academy Student** | ~$10/ay | Tier 0–II modüller | AD ileri modülleri kapsamayabilir; içerik listesini kontrol et |
| **HTB VIP+** | $25/ay / $223/yıl | Retired makineler, sınırsız Pwnbox | Pro Labs hariç; CRTeamer için Pro Labs daha değerli |
| **HTB PRO** | $49/ay / $490/yıl | Tüm Pro Labs (Dante, RastaLabs, Vulnlab vb.) | Pahalı; ancak 1 ay alıp RastaLabs/Dante bitirilebilir |
| **CRTP Lab** | $199–249 / 30 gün | Yapılandırılmış AD + Sliver C2 + sınav denemesi | En iyi “tek paket” ama bütçe ister; indirim dönemlerini bekle |

**Karar:**
- **Şimdi:** 0 TL plan (kendi lab + Attacktive Directory + HTB ücretsiz + Sliver).
- **Takıldığın yerde:** 1 ay TryHackMe MAX (~$18–19) veya HTB Academy Student (~$10) al; iptal et.
- **İleri seviye:** CRTP’yi indirimde ($199) al; CRTE’yi ancak CRTP sonrası düşün.

---

## 5. Neden CRTP/CRTE/Pahalı Lablara Şimdi Gerek Yok?

Senin labında zaten:
- AD enumeration, Kerberoast/AS-REP, DCSync, ACL abuse, zayıf servis, LSASS, DA oturumu, SRP, SMB var.
- Eksik olan C2/initial access **ücretsiz** araçlarla eklenebilir.
- Guided öğrenme için Attacktive Directory + ücretsiz HTB makineleri yeterli.

Bu yüzden önce **0 TL plan** ile 1–2 hafta çalış; tıkanırsan küçük bir abonelikle destekle. CRTP’yi “her şeyi yapılandırılmış öğrenmek” için sakla.

---

## 6. Ücretsiz Lab Kurulumundan Kaçınma Notu

GOAD-Light ücretsiz ama 3 ek VM ister; senin makinen 3 VM (Kali + DC + Win11) ile zaten yüklü. Bu yüzden:
- GOAD’ı **şimdi kurma**; kendi labın + Attacktive Directory ile devam et.
- İleride daha güçlü bir makine/Proxmox varsa GOAD-Light veya Ludus’a geç.
- Bu, “lab kurulumu” yorgunluğunu tekrar etmemek için önemli.

---

## 7. Kaynaklar

- TryHackMe Attacktive Directory: https://tryhackme.com/room/attactivedirectory
- TryHackMe fiyatlandırma/öğrenci: https://tryhackme.com/pricing
- HTB fiyatlandırma: https://www.hackthebox.com/pricing
- HTB Academy öğrenci: https://academy.hackthebox.com/
- GOAD: https://github.com/Orange-Cyberdefense/GOAD
- Sliver: https://github.com/BishopFox/sliver
- Havoc: https://github.com/HavocFramework/Havoc
- BloodHound: https://github.com/SpecterOps/BloodHound

---

*Son güncelleme: 7 Aralık 2026 — ücretsiz/öğrenci dostu plan.*

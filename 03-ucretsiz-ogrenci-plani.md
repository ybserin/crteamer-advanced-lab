# Ücretsiz ve öğrenci dostu çalışma planı

Bu plan 7 Aralık 2026'da çıkarıldı. Fiyatlar ve öğrenci indirimleri değişebilir. Bir şey almadan önce resmi sayfaya bak.

## Kısa cevap

Neredeyse tamamen ücretsiz ilerleyebilirsin. Kendi labında DC, Win11, Kali, AD, SMB, SPN, SRP, DCSync, zayıf servis ve ACL zinciri zaten vardı. O gün eksik olan C2 ve initial access için Sliver veya Havoc ücretsiz. Dışarıda TryHackMe'nin Attacktive Directory odası ve HTB'nin aktif makineleri de ücretsiz.

GOAD ve MINILAB ücretsiz ama ek VM istiyor. Makinen üç VM ile zaten doluyken onları kurmak şart değil.

## Bu hafta için sıfır maliyetli plan

### Gün 1: Ücretsiz AD odası

TryHackMe üzerinde Attacktive Directory odasını çöz. AD enum, SMB, LDAP, Kerbrute, AS-REP, Kerberoast, DCSync ve PTH mantığını oturtmak için iyi. Çıktı olarak kendi cheat sheet'e yeni komutları ekle.

### Gün 2: Kendi labında enum ve Kerberoast

Kali'den:

```bash
nxc smb 10.0.2.4 -u test.user -p 'Password123!' --shares
nxc ldap 10.0.2.4 -u test.user -p 'Password123!' --users --groups
GetUserSPNs.py lab.local/test.user:'Password123!' -dc-ip 10.0.2.4 -request
```

Hashcat:

```bash
hashcat -m 13100 hashes.txt /usr/share/wordlists/rockyou.txt --rules-file /usr/share/hashcat/rules/best64.rule
```

`Summer2026!` hedefli kelime listesiyle de bulunabilir. Sonrasında `svc_sql` ile kontrollü DCSync testi yap.

### Gün 3: Privesc ve credential

Win11'de `VulnSvc` zayıf ACL'ini kullan. `test.user` olarak `svc.exe` dosyasını değiştir ve SYSTEM ol. SYSTEM ile LSASS dump al, Win11'deki Administrator oturumundan cached domain admin credential'ını çıkar. Alternatif olarak `test.user → helpdesk → svc_sql` ACL zincirini dene.

### Gün 4: Ücretsiz C2 ve initial access

Kali'ye Sliver kur:

```bash
curl https://sliver.sh/install | sudo bash
sliver-server
```

HTTPS listener ve Windows payload üret. LabShare üzerinden LNK, ISO veya HTA teslim et. Amaç 30 dakika içinde C2'yi ayağa kaldırmak.

### Gün 5: Ücretsiz platformlar

HTB ücretsiz üyelikte 20 aktif makine var. Bir AD makinesi seç. TryHackMe'de Attacktive Directory dışında Red Team Recon, Red Team OPSEC, Red Team Fundamentals ve Intro to Antivirus odaları ücretsiz. Farklı ortamda enum ve privesc tekrarı yap.

### Gün 6: 5 saatlik süreli prova

Kendi labında `test.user` ile başla. Enum, privesc, credential, Kerberoast, DCSync ve DA zincirini kur. C2'yi sıfırdan kur ve süreyi 5 saat tut. AI kullanma, notlarını offline tut.

### Gün 7: Tekrar ve eksikler

Zayıf kaldığın konulara bak: ADCS, delegation, RBCD, JEA, CLM, GPO abuse. Cheat sheet'e eksik komutları ekle ve ekran görüntülerini al.

## Ücretsiz kaynaklar

Lab ve platformlar:

- TryHackMe Attacktive Directory: https://tryhackme.com/room/attactivedirectory
- TryHackMe ücretsiz Red Team odaları: Red Team Recon, Red Team OPSEC, Red Team Fundamentals, Intro to Antivirus
- HTB ücretsiz plan: 20 aktif makine, 80'den fazla challenge, 2 saatlik Pwnbox denemesi. https://www.hackthebox.com/
- GOAD, GOAD-Light ve MINILAB: https://github.com/Orange-Cyberdefense/GOAD
- Ludus: https://docs.ludus.cloud/
- Vulnlab ve HTB writeup'ları

Araçlar:

- Sliver: https://github.com/BishopFox/sliver
- Havoc: https://github.com/HavocFramework/Havoc
- Mythic: https://github.com/its-a-feature/Mythic
- BloodHound CE: https://github.com/SpecterOps/BloodHound
- Impacket, NetExec, Rubeus, Mimikatz, Certipy ve BloodHound.py ücretsiz.

Okuma:

- ADSecurity: https://adsecurity.org/
- Harmj0y: https://www.harmj0y.net/blog/
- ired.team: https://www.ired.team/
- HackTricks: https://book.hacktricks.xyz/
- The Hacker Recipes: https://www.thehacker.recipes/
- SpecterOps: https://posts.specterops.io/
- LOLBAS: https://lolbas-project.github.io/
- PayloadsAllTheThings: https://github.com/swisskyrepo/PayloadsAllTheThings
- MITRE ATT&CK: https://attack.mitre.org/
- IppSec ve The Cyber Mentor videoları

## Ucuz seçenekler

| Seçenek | Yaklaşık fiyat | Ne veriyor | Not |
|---|---|---|---|
| TryHackMe Premium öğrenci | Yıllık $100-107, aylık $8.4-9 | Premium odalar, başlangıç path'leri, sınırsız AttackBox | Red Teaming path MAX'e geçti, Premium tam kapsamıyor |
| TryHackMe MAX | Yıllık aylık $18-19 | Red Teaming path, ileri odalar, cloud lab | Öğrenci indirimi yok. Bir ay alıp bitirilebilir |
| HTB Academy Student | Aylık $10 | Tier 0-2 modüller | İleri AD modülleri eksik olabilir, içerik listesine bak |
| HTB VIP+ | $25/ay veya $223/yıl | Retired makineler, sınırsız Pwnbox | Pro Labs dahil değil |
| HTB PRO | $49/ay veya $490/yıl | Dante, RastaLabs, Vulnlab ve diğer Pro Labs | Pahalı. Bir ay alıp RastaLabs ve Dante bitirilebilir |
| CRTP Lab | 30 gün $199-249 | AD, Sliver C2 ve bir sınav denemesi | Tek pakette en derli toplu seçenek, indirim beklenebilir |

Karar:

- Şimdi sıfır maliyetli planı çalış: kendi labın, Attacktive Directory, HTB ücretsiz ve Sliver.
- Takıldığın yerde bir ay TryHackMe MAX veya HTB Academy Student al, sonra iptal et.
- İleri seviye için CRTP'yi indirimde al. CRTE'yi CRTP'den sonra düşün.

## Neden şimdi pahalı lablara gerek yok

Kendi labında AD enum, Kerberoast, AS-REP, DCSync, ACL abuse, zayıf servis, LSASS, DA oturumu, SRP ve SMB var. Eksik olan C2 ve initial access ücretsiz araçlarla eklenebiliyor. Guided öğrenme için Attacktive Directory ve ücretsiz HTB makineleri yeterli.

Önce sıfır maliyetli planla birkaç hafta çalış. Tıkanırsan küçük bir abonelik al. CRTP'yi yapılandırılmış öğrenme için sakla.

## GOAD kurulumundan neden uzak durmalısın

GOAD-Light ücretsiz ama üç ek VM istiyor. Makinen üç VM ile zaten yüklü. O yüzden GOAD'ı o sırada kurmadım. Daha güçlü bir makine veya Proxmox ortamı olursa GOAD-Light ya da Ludus'a geçilebilir. Aynı kurulum yorgunluğunu tekrar yaşamamak için önemli.

## Kaynaklar

- TryHackMe Attacktive Directory: https://tryhackme.com/room/attactivedirectory
- TryHackMe fiyatlandırma: https://tryhackme.com/pricing
- HTB fiyatlandırma: https://www.hackthebox.com/pricing
- HTB Academy: https://academy.hackthebox.com/
- GOAD: https://github.com/Orange-Cyberdefense/GOAD
- Sliver: https://github.com/BishopFox/sliver
- Havoc: https://github.com/HavocFramework/Havoc
- BloodHound: https://github.com/SpecterOps/BloodHound

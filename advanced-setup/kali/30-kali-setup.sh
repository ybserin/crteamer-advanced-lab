#!/usr/bin/env bash
# CRTeamer advanced lab - Kali setup
set -u
LAB_USER="${LAB_USER:-ybserin}"
export DEBIAN_FRONTEND=noninteractive

echo "[*] hosts entries"
for h in "10.0.2.3 portal.lab.local" "10.0.2.3 files.lab.local" "10.0.2.3 c2.lab.local" "10.0.2.3 intranet.lab.local" "10.0.2.3 svc-krb.lab.local" "10.0.2.4 WIN-AHEKOF54CB1.lab.local" "10.0.2.5 Win11.lab.local"; do
  grep -qF "$h" /etc/hosts || echo "$h" | sudo tee -a /etc/hosts >/dev/null
done

echo "[*] directories + wordlists"
sudo mkdir -p /opt/crteamer/{tools/windows,payloads,loot,notes,wordlists,www/portal,www/files,nginx}
cat <<'EOF' | sudo tee /opt/crteamer/wordlists/lab-passwords.txt >/dev/null
Password123!
Summer2026!
Legacy2026!
Helpdesk2026!
Str0ng!Pass2026
Web2026!
Krb2026!
Wsq2026!
Vboxuser2026!
EOF
cat <<'EOF' | sudo tee /opt/crteamer/wordlists/lab-users.txt >/dev/null
administrator
test.user
sec.user
svc_sql
svc_legacy
helpdesk
svc_web
svc_krb
EOF
sudo chown -R "$LAB_USER:$LAB_USER" /opt/crteamer

echo "[*] web content"
cat <<'EOF' | sudo tee /opt/crteamer/www/portal/index.html >/dev/null
<!doctype html><html><head><meta charset="utf-8"><title>LAB Intranet Portal</title>
<style>body{font-family:Segoe UI,Arial;background:#0f172a;color:#e2e8f0;display:flex;align-items:center;justify-content:center;height:100vh;margin:0}.card{background:#1e293b;padding:32px;border-radius:12px;width:360px}h1{font-size:20px;margin-top:0}input,button{width:100%;padding:10px;margin:6px 0;box-sizing:border-box;border-radius:6px;border:1px solid #334155;background:#0f172a;color:#e2e8f0}button{background:#2563eb;border:0;cursor:pointer}.hint{font-size:12px;color:#94a3b8;margin-top:10px}</style></head>
<body><div class="card"><h1>LAB Intranet Portal</h1><form action="#" method="post"><label>Kullanici</label><input name="username" placeholder="LAB\\test.user"><label>Parola</label><input type="password" name="password"><button type="submit">Giris Yap</button></form><div class="hint">Lab-only intranet portal (CRTeamer training).</div></div></body></html>
EOF
echo "CRTeamer staging: put payloads here" | sudo tee /opt/crteamer/www/files/README.txt >/dev/null
sudo chmod -R a+rX /opt/crteamer/www

echo "[*] nginx site config"
sudo tee /etc/nginx/sites-available/crteamer-lab >/dev/null <<'EOF'
server {
    listen 80;
    server_name portal.lab.local intranet.lab.local;
    root /opt/crteamer/www/portal;
    index index.html;
    location / { try_files $uri $uri/ =404; }
}
server {
    listen 80;
    server_name files.lab.local;
    root /opt/crteamer/www/files;
    autoindex on;
    location / { try_files $uri $uri/ =404; }
}
server {
    listen 80 default_server;
    server_name _;
    return 404;
}
EOF
sudo ln -sf /etc/nginx/sites-available/crteamer-lab /etc/nginx/sites-enabled/crteamer-lab
sudo rm -f /etc/nginx/sites-enabled/default

echo "[*] nginx stream module + SNI redirector (443 -> Sliver 127.0.0.1:8443)"
if [ ! -f /usr/lib/nginx/modules/ngx_stream_module.so ]; then
  sudo apt-get update -qq >/dev/null 2>&1
  sudo apt-get install -y -qq libnginx-mod-stream >/dev/null 2>&1 || true
fi
if [ -f /usr/lib/nginx/modules/ngx_stream_module.so ]; then
  sudo cp -n /etc/nginx/nginx.conf /etc/nginx/nginx.conf.crteamer.bak 2>/dev/null || true
  if ! grep -q 'stream_ssl_preread' /etc/nginx/nginx.conf; then
    cat <<'EOF' | sudo tee -a /etc/nginx/nginx.conf >/dev/null

stream {
    map $ssl_preread_server_name $c2_backend {
        c2.lab.local 127.0.0.1:8443;
        default 127.0.0.1:9;
    }
    server {
        listen 443;
        ssl_preread on;
        proxy_pass $c2_backend;
    }
}
EOF
  fi
  echo "[+] stream SNI config installed"
else
  echo "[!] ngx_stream_module.so yok; sadece HTTP redirector/portal aktif"
fi
sudo nginx -t 2>&1 | tail -2
sudo systemctl enable --now nginx >/dev/null 2>&1
sudo systemctl restart nginx

echo "[*] Sliver C2 install"
if ! command -v sliver-server >/dev/null 2>&1; then
  curl -fsSL -m 45 https://sliver.sh/install -o /tmp/sliver-install.sh && sudo bash /tmp/sliver-install.sh >/tmp/sliver-install.log 2>&1 || echo "[!] sliver install failed (see /tmp/sliver-install.log)"
fi
command -v sliver-server sliver 2>/dev/null || true

echo "[*] Chisel + helper tools"
if ! command -v chisel >/dev/null 2>&1; then
  sudo apt-get install -y -qq chisel >/dev/null 2>&1 || go install github.com/jpillora/chisel@latest >/dev/null 2>&1 && sudo cp "$HOME/go/bin/chisel" /usr/local/bin/chisel 2>/dev/null || true
fi
if [ -x "$HOME/go/bin/chisel" ] && ! command -v chisel >/dev/null 2>&1; then sudo cp "$HOME/go/bin/chisel" /usr/local/bin/chisel; fi

echo "[*] Windows tool downloads (best effort)"
cd /opt/crteamer/tools/windows
for pair in \
  "Rubeus.exe|https://github.com/Flangvik/SharpCollection/raw/master/NetFramework_4.7_Any/Rubeus.exe" \
  "Seatbelt.exe|https://github.com/Flangvik/SharpCollection/raw/master/NetFramework_4.7_Any/Seatbelt.exe" \
  "Certify.exe|https://github.com/Flangvik/SharpCollection/raw/master/NetFramework_4.7_Any/Certify.exe" \
  "SharpHound.exe|https://github.com/Flangvik/SharpCollection/raw/master/NetFramework_4.7_Any/SharpHound.exe" \
  "SharpUp.exe|https://github.com/Flangvik/SharpCollection/raw/master/NetFramework_4.7_Any/SharpUp.exe" \
  "PrintSpoofer64.exe|https://github.com/itm4n/PrintSpoofer/releases/download/v1.0/PrintSpoofer64.exe" \
  "PowerView.ps1|https://raw.githubusercontent.com/PowerShellMafia/PowerSploit/master/Recon/PowerView.ps1"; do
  name="${pair%%|*}"; url="${pair#*|}"
  [ -s "$name" ] || curl -fsSL -m 25 -o "$name" "$url" 2>/dev/null || rm -f "$name"
done
if [ ! -s chisel.exe ]; then
  curl -fsSL -m 30 -o /tmp/chisel.gz https://github.com/jpillora/chisel/releases/download/v1.10.1/chisel_1.10.1_windows_amd64.gz 2>/dev/null && gunzip -c /tmp/chisel.gz > chisel.exe 2>/dev/null || rm -f chisel.exe
fi
if [ ! -s mimikatz.exe ]; then
  curl -fsSL -m 25 -o /tmp/mimikatz.zip https://github.com/gentilkiwi/mimikatz/releases/latest/download/mimikatz_trunk.zip 2>/dev/null && unzip -o -q /tmp/mimikatz.zip -d /tmp/mimikatz && cp /tmp/mimikatz/x64/mimikatz.exe . 2>/dev/null || true
fi
ls -lh /opt/crteamer/tools/windows 2>/dev/null | head -15

echo "[*] verify"
nginx -t 2>&1 | tail -1
systemctl is-active nginx
getent hosts portal.lab.local c2.lab.local files.lab.local | head -5
echo "===KALI_SETUP_DONE==="

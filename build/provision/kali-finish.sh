#!/usr/bin/env bash
# CRTeamer build - Kali finish:
#   - stage initial-access files + payload builds into /opt/crteamer/www/files
#   - copy Windows tools into /opt/crteamer/www/files/tools (http://files.lab.local/tools/)
#   - enable sliver/nginx and start the HTTPS listener behind the nginx SNI redirector
set -u
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
LAB_USER="${LAB_USER:-kali}"
WEBROOT="/opt/crteamer/www/files"
TOOLS="/opt/crteamer/tools/windows"

systemctl enable --now sliver >/dev/null 2>&1 || true
systemctl enable --now nginx >/dev/null 2>&1 || true
systemctl restart nginx >/dev/null 2>&1 || true

mkdir -p "$WEBROOT" "$WEBROOT/tools"

# Initial-access staging files
[ -f /tmp/lnk-test.ps1 ] && cp -f /tmp/lnk-test.ps1 "$WEBROOT/lnk-test.ps1"
[ -f /tmp/Onboarding_Form.hta ] && cp -f /tmp/Onboarding_Form.hta "$WEBROOT/Onboarding_Form.hta"

# Compile lab payloads from repo sources (best effort; needs mingw-w64)
if [ -f /tmp/helper.c ] || [ -f /tmp/svc_imp.c ]; then
  if ! command -v x86_64-w64-mingw32-gcc >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq mingw-w64 >/dev/null 2>&1 || true
  fi
  if command -v x86_64-w64-mingw32-gcc >/dev/null 2>&1; then
    if [ -f /tmp/helper.c ]; then
      x86_64-w64-mingw32-gcc -shared -O2 -o "$WEBROOT/helper_test.dll" /tmp/helper.c >/dev/null 2>&1 && echo "[+] built helper_test.dll" || echo "[!] helper_test.dll build failed"
    fi
    if [ -f /tmp/svc_imp.c ]; then
      x86_64-w64-mingw32-gcc -O2 -o "$WEBROOT/svc_imp.exe" /tmp/svc_imp.c >/dev/null 2>&1 && echo "[+] built svc_imp.exe" || echo "[!] svc_imp.exe build failed"
    fi
  else
    echo "[!] mingw-w64 not available; helper_test.dll/svc_imp.exe not built"
  fi
fi

# Tools directory
cp -f "$TOOLS"/* "$WEBROOT/tools/" 2>/dev/null || true
[ -f "$WEBROOT/helper_test.dll" ] && cp -f "$WEBROOT/helper_test.dll" "$WEBROOT/tools/helper_test.dll"
if [ ! -s "$WEBROOT/tools/README.txt" ]; then
  echo "CRTeamer lab tools. Lab-only use." > "$WEBROOT/tools/README.txt"
fi

chmod -R a+rX /opt/crteamer/www /opt/crteamer/tools 2>/dev/null || true
chown -R "$LAB_USER:$LAB_USER" /opt/crteamer 2>/dev/null || true

# Sliver operator config for LAB_USER (sliver.sh installs /root/sliver-server)
CFG_DIR="/home/${LAB_USER}/.sliver-client/configs"
mkdir -p "$CFG_DIR"
if ! ls "$CFG_DIR"/*.cfg >/dev/null 2>&1; then
  if [ -x /root/sliver-server ]; then
    /root/sliver-server operator --name "$LAB_USER" --lhost 127.0.0.1 --permissions all --save "$CFG_DIR/${LAB_USER}_127.0.0.1.cfg" >/tmp/sliver-operator.log 2>&1 || true
  fi
fi
chown -R "$LAB_USER:$LAB_USER" "/home/${LAB_USER}/.sliver-client" 2>/dev/null || true
CFG="$(ls -1 "$CFG_DIR"/*.cfg 2>/dev/null | head -1 || true)"

for _ in $(seq 1 20); do
  systemctl is-active --quiet sliver && break
  sleep 1
done

if [ -n "$CFG" ] && command -v tmux >/dev/null 2>&1; then
  su - "$LAB_USER" -c "tmux kill-session -t sliver-console 2>/dev/null; tmux new-session -d -s sliver-console 'sliver --config $CFG console'" >/dev/null 2>&1 || true
  sleep 4
  su - "$LAB_USER" -c "tmux send-keys -t sliver-console 'https --lhost 127.0.0.1 --lport 8443 --domain c2.lab.local' Enter" >/dev/null 2>&1 || true
  sleep 4
else
  echo "[!] sliver operator config or tmux missing; start the HTTPS listener manually"
fi

echo "===KALI_FINISH_DONE==="
systemctl is-active sliver nginx 2>/dev/null | tr '\n' ' '; echo
ls -1 "$WEBROOT" 2>/dev/null | head -20

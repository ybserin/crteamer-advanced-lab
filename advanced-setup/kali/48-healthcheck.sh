#!/usr/bin/env bash
# CRTeamer Advanced Lab - Kali-side healthcheck
# Usage: sudo bash advanced-setup/kali/48-healthcheck.sh
set -u
ok=0; fail=0
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then echo "[OK]   $name"; ok=$((ok+1)); else echo "[FAIL] $name"; fail=$((fail+1)); fi; }

echo "=== CRTeamer Lab Healthcheck ==="
check "ssh service" systemctl is-active --quiet ssh
check "nginx service" systemctl is-active --quiet nginx
check "sliver service" systemctl is-active --quiet sliver
check "sliver listener 8443" bash -c "ss -ltn | grep -q 127.0.0.1:8443"
check "portal.lab.local HTTP 200" bash -c "test \"\$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://portal.lab.local/)\" = 200"
check "files.lab.local HTTP 200" bash -c "test \"\$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://files.lab.local/)\" = 200"
check "tools dir HTTP 200" bash -c "test \"\$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://files.lab.local/tools/)\" = 200"
check "DC LDAP 389" bash -c "timeout 3 bash -c '</dev/tcp/10.0.2.4/389'"
check "DC SMB 445" bash -c "timeout 3 bash -c '</dev/tcp/10.0.2.4/445'"
check "Win11 WinRM 5985" bash -c "timeout 3 bash -c '</dev/tcp/10.0.2.5/5985'"
check "DC WinRM blocked from Kali" bash -c "! timeout 2 bash -c '</dev/tcp/10.0.2.4/5985' 2>/dev/null"
check "certsrv returns 401" bash -c "test \"\$(curl -s -o /dev/null -w '%{http_code}' -m 5 http://10.0.2.4/certsrv/)\" = 401"
check "internal segment direct blocked" bash -c "! timeout 2 bash -c '</dev/tcp/10.10.0.4/8080' 2>/dev/null"
echo "=== Summary: OK=$ok FAIL=$fail ==="

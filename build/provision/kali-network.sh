#!/usr/bin/env bash
# CRTeamer build - make the Kali NAT IP deterministic (10.0.2.3).
# The lab DNS records and the NAT port-forward (2223 -> 10.0.2.3:22) expect this IP.
set -u

IP="${KALI_IP:-10.0.2.3}"
GW="${KALI_GW:-10.0.2.1}"
DNS="${KALI_DNS:-1.1.1.1}"
PREFIX="${KALI_PREFIX:-24}"

IFACE="$(ip -o -4 route show default 2>/dev/null | awk '{print $5}' | head -1)"
if [ -z "$IFACE" ]; then
  IFACE="$(ip -o -4 addr show scope global 2>/dev/null | awk '{print $2}' | head -1)"
fi
if [ -z "$IFACE" ]; then
  echo "[!] No IPv4 interface found; cannot configure static IP"
  exit 1
fi

echo "[*] Configuring $IFACE -> $IP/$PREFIX gw $GW dns $DNS"

if command -v nmcli >/dev/null 2>&1 && nmcli -t -f RUNNING general 2>/dev/null | grep -q running; then
  CON="$(nmcli -t -f NAME,DEVICE con show --active 2>/dev/null | awk -F: -v d="$IFACE" '$2==d{print $1; exit}')"
  if [ -z "$CON" ]; then
    CON="$(nmcli -t -f NAME,DEVICE con show 2>/dev/null | awk -F: -v d="$IFACE" '$2==d{print $1; exit}')"
  fi
  if [ -z "$CON" ]; then
    CON="$(nmcli -t -f NAME con show 2>/dev/null | head -1)"
  fi
  if [ -n "$CON" ]; then
    nmcli con mod "$CON" ipv4.method manual ipv4.addresses "$IP/$PREFIX" ipv4.gateway "$GW" ipv4.dns "$DNS" connection.autoconnect yes >/dev/null 2>&1 || true
    nmcli con up "$CON" >/dev/null 2>&1 || true
  fi
elif [ -d /etc/netplan ]; then
  cat > /etc/netplan/99-crteamer-lab.yaml <<EOF
network:
  version: 2
  ethernets:
    $IFACE:
      dhcp4: no
      addresses: [$IP/$PREFIX]
      routes:
        - to: default
          via: $GW
      nameservers:
        addresses: [$DNS]
EOF
  chmod 600 /etc/netplan/99-crteamer-lab.yaml 2>/dev/null || true
  netplan apply >/dev/null 2>&1 || true
else
  ip addr flush dev "$IFACE" 2>/dev/null || true
  ip addr add "$IP/$PREFIX" dev "$IFACE" 2>/dev/null || true
  ip link set "$IFACE" up 2>/dev/null || true
  ip route replace default via "$GW" dev "$IFACE" 2>/dev/null || true
  echo "nameserver $DNS" > /etc/resolv.conf
fi

# Fallback: make sure the address is present even if the network manager did not apply it.
if ! ip -4 addr show dev "$IFACE" 2>/dev/null | grep -q "inet $IP/"; then
  ip addr add "$IP/$PREFIX" dev "$IFACE" 2>/dev/null || true
fi

echo "===KALI_NETWORK_DONE==="
ip -4 -o addr show | awk '{print $2, $4}'
ip route show default 2>/dev/null || true

#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

ensure_dirs
need_cmd wg

MODE="${1:-split}"
SERVER_KEY="$WG_DIR/server.key"
CLIENT_KEY="$WG_DIR/client.key"
SERVER_PUB="$WG_DIR/server.pub"
CLIENT_PUB="$WG_DIR/client.pub"

umask 077
[[ -f "$SERVER_KEY" ]] || wg genkey | tee "$SERVER_KEY" | wg pubkey > "$SERVER_PUB"
[[ -f "$CLIENT_KEY" ]] || wg genkey | tee "$CLIENT_KEY" | wg pubkey > "$CLIENT_PUB"

if [[ "$MODE" == "full" ]]; then
  CLIENT_ALLOWED='0.0.0.0/0'
else
  CLIENT_ALLOWED='10.10.0.0/24,10.200.0.1/32'
fi

cat > "$WG_DIR/server.conf" <<EOF
[Interface]
Address = $WG_SERVER_TUN
ListenPort = 51820
PrivateKey = $(cat "$SERVER_KEY")

[Peer]
PublicKey = $(cat "$CLIENT_PUB")
AllowedIPs = 10.200.0.2/32,192.168.50.0/24
PersistentKeepalive = 15
EOF

cat > "$WG_DIR/client.conf" <<EOF
[Interface]
Address = $WG_CLIENT_TUN
PrivateKey = $(cat "$CLIENT_KEY")

[Peer]
PublicKey = $(cat "$SERVER_PUB")
Endpoint = $WAN_SERVER_ADDR:51820
AllowedIPs = $CLIENT_ALLOWED
PersistentKeepalive = 15
EOF

write_status wireguard-config "Generated WireGuard configs in mode=$MODE"
log "WireGuard configuration written to $WG_DIR"
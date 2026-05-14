#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

ensure_dirs
need_cmd openvpn
MODE="${1:-split}"

if command -v easyrsa >/dev/null 2>&1; then
  EASYRSA_BIN="$(command -v easyrsa)"
  EASYRSA_HOME="$(cd "$(dirname "$EASYRSA_BIN")" && pwd)"
elif [[ -x /usr/share/easy-rsa/easyrsa ]]; then
  EASYRSA_BIN=/usr/share/easy-rsa/easyrsa
  EASYRSA_HOME=/usr/share/easy-rsa
else
  echo "Easy-RSA not found. Install easy-rsa before running this script." >&2
  exit 1
fi

PUSH_RULE='push "route 10.10.0.0 255.255.255.0"'
if [[ "$MODE" == "full" ]]; then
  PUSH_RULE='push "redirect-gateway def1 bypass-dhcp"'
fi

PKI_DIR="$OVPN_DIR/pki"
mkdir -p "$PKI_DIR"

pushd "$OVPN_DIR" >/dev/null
export EASYRSA_BATCH=1
export EASYRSA_PKI="$PKI_DIR"
export EASYRSA="$EASYRSA_HOME"
[[ -f "$PKI_DIR/ca.crt" ]] || "$EASYRSA_BIN" init-pki
[[ -f "$PKI_DIR/ca.crt" ]] || "$EASYRSA_BIN" build-ca nopass
[[ -f "$PKI_DIR/issued/server.crt" ]] || "$EASYRSA_BIN" build-server-full server nopass
[[ -f "$PKI_DIR/issued/client1.crt" ]] || "$EASYRSA_BIN" build-client-full client1 nopass
[[ -f "$PKI_DIR/dh.pem" ]] || "$EASYRSA_BIN" gen-dh
popd >/dev/null

mkdir -p "$OVPN_DIR/ccd"
cat > "$OVPN_DIR/ccd/client1" <<EOF
iroute 192.168.50.0 255.255.255.0
EOF

cat > "$OVPN_DIR/server.conf" <<EOF
port 1194
proto udp
local $WAN_SERVER_ADDR
dev tun0
user root
group root
persist-key
persist-tun
topology subnet
server 10.210.0.0 255.255.255.0
client-config-dir $OVPN_DIR/ccd
route 192.168.50.0 255.255.255.0
$PUSH_RULE
keepalive 10 60
verb 3
status $OVPN_DIR/server.status
log-append $OVPN_DIR/server.log
ca $PKI_DIR/ca.crt
cert $PKI_DIR/issued/server.crt
key $PKI_DIR/private/server.key
dh $PKI_DIR/dh.pem
EOF

cat > "$OVPN_DIR/client.conf" <<EOF
client
dev tun0
proto udp
remote $WAN_SERVER_ADDR 1194
nobind
persist-key
persist-tun
auth-nocache
remote-cert-tls server
verb 3
log-append $OVPN_DIR/client.log
ca $PKI_DIR/ca.crt
cert $PKI_DIR/issued/client1.crt
key $PKI_DIR/private/client1.key
EOF

write_status openvpn-config "Generated OpenVPN PKI and configs in mode=$MODE"
log "OpenVPN configuration written to $OVPN_DIR"
#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
need_cmd openvpn
MODE="${1:-split}"

[[ -f "$OVPN_DIR/server.conf" ]] || "$ROOT_DIR/scripts/generate_openvpn.sh" "$MODE"

pkill -f "$OVPN_DIR/server.conf" 2>/dev/null || true
pkill -f "$OVPN_DIR/client.conf" 2>/dev/null || true
rm -f "$STATE_DIR/openvpn-server.pid" "$STATE_DIR/openvpn-client.pid"

ns "$NS_SERVER" bash -lc "nohup openvpn --config '$OVPN_DIR/server.conf' >/dev/null 2>&1 & echo \$!" > "$STATE_DIR/openvpn-server.pid"
sleep 2
ns "$NS_CLIENT" bash -lc "nohup openvpn --config '$OVPN_DIR/client.conf' >/dev/null 2>&1 & echo \$!" > "$STATE_DIR/openvpn-client.pid"
sleep 4

enable_forwarding "$NS_SERVER"
enable_forwarding "$NS_CLIENT"
reset_firewall "$NS_SERVER"
reset_firewall "$NS_CLIENT"
ns "$NS_SERVER" iptables -A FORWARD -i tun0 -o veth-srv-lan -j ACCEPT
ns "$NS_SERVER" iptables -A FORWARD -i veth-srv-lan -o tun0 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -i veth-cli-br -o tun0 -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -i tun0 -o veth-cli-br -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

if [[ "$MODE" == "full" ]]; then
  ns "$NS_CLIENT" ip route replace default dev tun0
else
  ns "$NS_CLIENT" ip route replace 10.10.0.0/24 dev tun0
fi

write_status openvpn "OpenVPN is configured in mode=$MODE"
append_status openvpn "server pid: $(cat "$STATE_DIR/openvpn-server.pid")"
append_status openvpn "client pid: $(cat "$STATE_DIR/openvpn-client.pid")"
log "OpenVPN tunnel is up."
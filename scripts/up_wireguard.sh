#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
need_cmd wg

MODE="${1:-split}"
[[ -f "$WG_DIR/server.conf" ]] || "$ROOT_DIR/scripts/generate_wireguard.sh" "$MODE"

ns "$NS_SERVER" ip link del wg0 2>/dev/null || true
ns "$NS_CLIENT" ip link del wg0 2>/dev/null || true

ns "$NS_SERVER" ip link add wg0 type wireguard
ns "$NS_CLIENT" ip link add wg0 type wireguard
ns "$NS_SERVER" ip addr add "$WG_SERVER_TUN" dev wg0
ns "$NS_CLIENT" ip addr add "$WG_CLIENT_TUN" dev wg0
ns "$NS_SERVER" wg setconf wg0 "$WG_DIR/server.conf"
ns "$NS_CLIENT" wg setconf wg0 "$WG_DIR/client.conf"
ns "$NS_SERVER" ip link set wg0 up
ns "$NS_CLIENT" ip link set wg0 up

ns "$NS_SERVER" ip route replace 192.168.50.0/24 dev wg0
ns "$NS_CLIENT" ip route replace 10.10.0.0/24 dev wg0

if [[ "$MODE" == "full" ]]; then
  ns "$NS_CLIENT" ip route replace default dev wg0
fi

enable_forwarding "$NS_SERVER"
enable_forwarding "$NS_CLIENT"
reset_firewall "$NS_SERVER"
reset_firewall "$NS_CLIENT"
ns "$NS_SERVER" iptables -A FORWARD -i wg0 -o veth-srv-lan -j ACCEPT
ns "$NS_SERVER" iptables -A FORWARD -i veth-srv-lan -o wg0 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -i veth-cli-br -o wg0 -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -i wg0 -o veth-cli-br -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

write_status wireguard "WireGuard is configured in mode=$MODE"
append_status wireguard "server peer: $(ns "$NS_SERVER" wg show wg0 peers || true)"
log "WireGuard tunnel is up."
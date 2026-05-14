#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
TUNNEL="${1:-wireguard}"
SCENARIO="${2:-allowedips}"

case "$TUNNEL:$SCENARIO" in
  wireguard:allowedips)
    ns "$NS_CLIENT" wg set wg0 peer "$(cat "$WG_DIR/server.pub")" allowed-ips 10.10.0.0/24,10.200.0.1/32
    log "Restored WireGuard AllowedIPs."
    ;;
  wireguard:route)
    ns "$NS_CLIENT" ip route replace 10.10.0.0/24 dev wg0
    log "Restored WireGuard client route."
    ;;
  openvpn:forward)
    enable_forwarding "$NS_CLIENT"
    log "Restored client forwarding."
    ;;
  openvpn:route)
    ns "$NS_CLIENT" ip route replace 10.10.0.0/24 dev tun0
    log "Restored OpenVPN client route."
    ;;
  *)
    echo "Usage: $0 [wireguard|openvpn] [allowedips|route|forward]" >&2
    exit 1
    ;;
esac

write_status repair "Repaired $TUNNEL failure: $SCENARIO"
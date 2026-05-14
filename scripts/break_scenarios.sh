#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
TUNNEL="${1:-wireguard}"
SCENARIO="${2:-allowedips}"

case "$TUNNEL:$SCENARIO" in
  wireguard:allowedips)
    ns "$NS_CLIENT" wg set wg0 peer "$(cat "$WG_DIR/server.pub")" allowed-ips 10.200.0.1/32
    log "Removed service subnet from WireGuard AllowedIPs. Handshake may remain healthy while branch traffic fails."
    ;;
  wireguard:route)
    ns "$NS_CLIENT" ip route del 10.10.0.0/24 dev wg0
    log "Removed client route to service subnet."
    ;;
  openvpn:forward)
    disable_forwarding "$NS_CLIENT"
    log "Disabled client forwarding for OpenVPN branch traffic."
    ;;
  openvpn:route)
    ns "$NS_CLIENT" ip route del 10.10.0.0/24 dev tun0
    log "Removed client route to service subnet for OpenVPN."
    ;;
  *)
    echo "Usage: $0 [wireguard|openvpn] [allowedips|route|forward]" >&2
    exit 1
    ;;
esac

write_status break "Injected $TUNNEL failure: $SCENARIO"
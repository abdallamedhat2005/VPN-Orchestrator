#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
TUNNEL="${1:-wireguard}"
ensure_dirs
STAMP="$(date +%Y%m%d-%H%M%S)"

case "$TUNNEL" in
  wireguard)
    OUTER_IF="veth-srv-wan"
    INNER_IF="wg0"
    ;;
  openvpn)
    OUTER_IF="veth-srv-wan"
    INNER_IF="tun0"
    ;;
  *)
    echo "Usage: $0 [wireguard|openvpn]" >&2
    exit 1
    ;;
esac

OUTER_PCAP="$CAPTURE_DIR/${TUNNEL}-outer-$STAMP.pcap"
INNER_PCAP="$CAPTURE_DIR/${TUNNEL}-inner-$STAMP.pcap"

log "Capturing outer encrypted traffic into $OUTER_PCAP"
ns "$NS_SERVER" timeout 8 tcpdump -i "$OUTER_IF" -w "$OUTER_PCAP" >/dev/null 2>&1 &
TCPDUMP_OUTER=$!
log "Capturing inner tunnel traffic into $INNER_PCAP"
ns "$NS_SERVER" timeout 8 tcpdump -i "$INNER_IF" -w "$INNER_PCAP" >/dev/null 2>&1 &
TCPDUMP_INNER=$!

sleep 1
ns "$NS_BRANCH" curl -fsS --max-time 5 "http://$SERVICE_HOST_ADDR:8080" >/dev/null || true
wait "$TCPDUMP_OUTER" || true
wait "$TCPDUMP_INNER" || true

write_status capture "Outer capture: $OUTER_PCAP"
append_status capture "Inner capture: $INNER_PCAP"
log "Packet capture complete."
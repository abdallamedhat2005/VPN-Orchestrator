#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

TUNNEL="${1:-wireguard}"
MODE="${2:-split}"
RESULT_FILE="$REPORT_DIR/${TUNNEL}-data-${MODE}.txt"
ensure_dirs

if [[ "$MODE" == "nat" ]]; then
  log "Enabling NAT on $NS_SERVER for branch traffic"
  ns "$NS_SERVER" iptables -t nat -C POSTROUTING -s 192.168.50.0/24 -o veth-srv-lan -j MASQUERADE 2>/dev/null || \
    ns "$NS_SERVER" iptables -t nat -A POSTROUTING -s 192.168.50.0/24 -o veth-srv-lan -j MASQUERADE
fi

{
  echo "Tunnel: $TUNNEL"
  echo "Mode: $MODE"
  echo
  echo "== Branch to service ICMP =="
  ns "$NS_BRANCH" ping -c 2 -W 2 "$SERVICE_HOST_ADDR" || true
  echo
  echo "== Client to service HTTP =="
  ns "$NS_CLIENT" curl -fsS --max-time 5 "http://$SERVICE_HOST_ADDR:8080" || true
  echo
  echo "== Branch to service HTTP =="
  ns "$NS_BRANCH" curl -fsS --max-time 5 "http://$SERVICE_HOST_ADDR:8080" || true
  echo
  echo "== Branch traceroute to service =="
  ns "$NS_BRANCH" traceroute -n -w 1 -q 1 "$SERVICE_HOST_ADDR" || true
  echo
  echo "== Server routes =="
  ns "$NS_SERVER" ip route
  echo
  echo "== Client routes =="
  ns "$NS_CLIENT" ip route
} > "$RESULT_FILE"

cp "$RESULT_FILE" "$(status_file data-plane)"
cat "$RESULT_FILE"
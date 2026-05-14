#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

TUNNEL="${1:-wireguard}"
ensure_dirs

case "$TUNNEL" in
  wireguard)
    log "Checking WireGuard control plane"
    ns "$NS_SERVER" wg show > "$REPORT_DIR/wireguard-control.txt"
    cp "$REPORT_DIR/wireguard-control.txt" "$(status_file control-plane)"
    cat "$REPORT_DIR/wireguard-control.txt"
    ;;
  openvpn)
    log "Checking OpenVPN control plane"
    {
      echo "=== server sockets ==="
      ns "$NS_SERVER" ss -ulpn || true
      echo "=== client sockets ==="
      ns "$NS_CLIENT" ss -ulpn || true
      echo "=== tun interfaces ==="
      ns "$NS_SERVER" ip addr show tun0 || true
      ns "$NS_CLIENT" ip addr show tun0 || true
      echo "=== openvpn status ==="
      cat "$OVPN_DIR/server.status" 2>/dev/null || true
    } > "$REPORT_DIR/openvpn-control.txt"
    cp "$REPORT_DIR/openvpn-control.txt" "$(status_file control-plane)"
    cat "$REPORT_DIR/openvpn-control.txt"
    ;;
  *)
    echo "Usage: $0 [wireguard|openvpn]" >&2
    exit 1
    ;;
esac
#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
for pid_file in "$STATE_DIR/openvpn-server.pid" "$STATE_DIR/openvpn-client.pid"; do
  if [[ -f "$pid_file" ]]; then
    kill "$(cat "$pid_file")" 2>/dev/null || true
    rm -f "$pid_file"
  fi
done
ns "$NS_SERVER" ip link del tun0 2>/dev/null || true
ns "$NS_CLIENT" ip link del tun0 2>/dev/null || true
write_status openvpn "OpenVPN is down"
log "OpenVPN tunnel removed."
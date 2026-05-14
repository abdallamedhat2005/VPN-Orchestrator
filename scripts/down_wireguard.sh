#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
ns "$NS_SERVER" ip link del wg0 2>/dev/null || true
ns "$NS_CLIENT" ip link del wg0 2>/dev/null || true
write_status wireguard "WireGuard is down"
log "WireGuard tunnel removed."
#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root

stop_service
for namespace in "$NS_SERVER" "$NS_CLIENT" "$NS_BRANCH" "$NS_SERVICE"; do
  ip netns del "$namespace" 2>/dev/null || true
done
rm -f "$STATE_DIR"/*.pid "$STATE_DIR"/*.status 2>/dev/null || true
log "Namespace lab removed."
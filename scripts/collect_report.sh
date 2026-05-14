#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

ensure_dirs
OUT="$REPORT_DIR/runbook-summary-$(date +%Y%m%d-%H%M%S).txt"

{
  echo "VPN Orchestrator Summary"
  echo "Generated: $(date -Is)"
  echo
  echo "State files:"
  ls -1 "$STATE_DIR"/*.status 2>/dev/null || true
  echo
  echo "Reports:"
  ls -1 "$REPORT_DIR" 2>/dev/null || true
  echo
  echo "Captures:"
  ls -1 "$CAPTURE_DIR"/*.pcap 2>/dev/null || true
} > "$OUT"

cp "$OUT" "$REPORT_DIR/latest.txt"
cat "$OUT"
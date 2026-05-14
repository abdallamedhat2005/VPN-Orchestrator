#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

ensure_dirs
OUT="$REPORT_DIR/comparison-$(date +%Y%m%d-%H%M%S).md"

{
  echo "# VPN Orchestrator Comparative Report"
  echo
  echo "Generated: $(date -Is)"
  echo
  echo "## Available Status Files"
  for file in "$STATE_DIR"/*.status; do
    [[ -e "$file" ]] || continue
    echo "### $(basename "$file")"
    echo '```'
    cat "$file"
    echo '```'
    echo
  done
  echo "## Control-plane Artifacts"
  for file in "$REPORT_DIR"/*control*.txt; do
    [[ -e "$file" ]] || continue
    echo "- $(basename "$file")"
  done
  echo
  echo "## Data-plane Artifacts"
  for file in "$REPORT_DIR"/*data*.txt; do
    [[ -e "$file" ]] || continue
    echo "- $(basename "$file")"
  done
  echo
  echo "## Capture Artifacts"
  ls -1 "$CAPTURE_DIR"/*.pcap 2>/dev/null || true
} > "$OUT"

cp "$OUT" "$REPORT_DIR/latest-report.md"
write_status comparison "Report written to $OUT"
cat "$OUT"
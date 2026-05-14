#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="$ROOT_DIR/state"
WG_DIR="$ROOT_DIR/output/wireguard"
OVPN_DIR="$ROOT_DIR/output/openvpn"
CAPTURE_DIR="$ROOT_DIR/captures"
REPORT_DIR="$ROOT_DIR/reports"
STATIC_DIR="$ROOT_DIR/static"

NS_SERVER="vpn-server"
NS_CLIENT="vpn-client"
NS_BRANCH="branch-host"
NS_SERVICE="service-host"

WAN_SERVER_IP="172.31.0.1/24"
WAN_SERVER_ADDR="172.31.0.1"
WAN_CLIENT_IP="172.31.0.2/24"
WAN_CLIENT_ADDR="172.31.0.2"
BRANCH_GW_IP="192.168.50.1/24"
BRANCH_GW_ADDR="192.168.50.1"
BRANCH_HOST_IP="192.168.50.10/24"
BRANCH_HOST_ADDR="192.168.50.10"
SERVICE_GW_IP="10.10.0.1/24"
SERVICE_GW_ADDR="10.10.0.1"
SERVICE_HOST_IP="10.10.0.10/24"
SERVICE_HOST_ADDR="10.10.0.10"

WG_SERVER_TUN="10.200.0.1/24"
WG_SERVER_TUN_ADDR="10.200.0.1"
WG_CLIENT_TUN="10.200.0.2/24"
WG_CLIENT_TUN_ADDR="10.200.0.2"

require_root() {
  if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Run as root inside the Linux VM." >&2
    exit 1
  fi
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing command: $1" >&2
    exit 1
  }
}

log() {
  printf '[%s] %s\n' "$(date '+%F %T')" "$*"
}

ns() {
  local namespace="$1"
  shift
  ip netns exec "$namespace" "$@"
}

status_file() {
  echo "$STATE_DIR/$1.status"
}

write_status() {
  local name="$1"
  shift
  mkdir -p "$STATE_DIR"
  printf '%s\n' "$*" > "$(status_file "$name")"
}

append_status() {
  local name="$1"
  shift
  printf '%s\n' "$*" >> "$(status_file "$name")"
}

reset_firewall() {
  local namespace="$1"
  ns "$namespace" iptables -F || true
  ns "$namespace" iptables -t nat -F || true
  ns "$namespace" iptables -P FORWARD ACCEPT || true
}

enable_forwarding() {
  local namespace="$1"
  ns "$namespace" sysctl -w net.ipv4.ip_forward=1 >/dev/null
}

disable_forwarding() {
  local namespace="$1"
  ns "$namespace" sysctl -w net.ipv4.ip_forward=0 >/dev/null
}

start_service() {
  mkdir -p "$STATIC_DIR" "$STATE_DIR"
  cat > "$STATIC_DIR/index.html" <<HTML
<html>
  <body>
    <h1>VPN Orchestrator Demo Service</h1>
    <p>$(date -Is)</p>
  </body>
</html>
HTML

  if [[ -f "$STATE_DIR/service.pid" ]] && kill -0 "$(cat "$STATE_DIR/service.pid")" 2>/dev/null; then
    return
  fi

  ns "$NS_SERVICE" bash -lc "cd '$STATIC_DIR' && nohup python3 -m http.server 8080 >/tmp/vpn-orchestrator-service.log 2>&1 & echo \$!" > "$STATE_DIR/service.pid"
}

stop_service() {
  if [[ -f "$STATE_DIR/service.pid" ]]; then
    kill "$(cat "$STATE_DIR/service.pid")" 2>/dev/null || true
    rm -f "$STATE_DIR/service.pid"
  fi
}

ensure_dirs() {
  mkdir -p "$STATE_DIR" "$WG_DIR" "$OVPN_DIR" "$CAPTURE_DIR" "$REPORT_DIR"
}
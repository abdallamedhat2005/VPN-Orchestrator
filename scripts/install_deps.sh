#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y wireguard openvpn easy-rsa iproute2 iptables nftables tcpdump traceroute curl python3 python3-venv netcat-openbsd
else
  cat <<EOF
Install these packages with your distro package manager:
  wireguard openvpn easy-rsa iproute2 iptables nftables tcpdump traceroute curl python3 python3-venv netcat-openbsd
EOF
fi
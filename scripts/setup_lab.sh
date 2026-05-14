#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

require_root
need_cmd ip
need_cmd python3
ensure_dirs

for namespace in "$NS_SERVER" "$NS_CLIENT" "$NS_BRANCH" "$NS_SERVICE"; do
  ip netns del "$namespace" 2>/dev/null || true
done

ip netns add "$NS_SERVER"
ip netns add "$NS_CLIENT"
ip netns add "$NS_BRANCH"
ip netns add "$NS_SERVICE"

ip link add veth-srv-wan type veth peer name veth-cli-wan
ip link add veth-cli-br type veth peer name veth-branch
ip link add veth-srv-lan type veth peer name veth-service

ip link set veth-srv-wan netns "$NS_SERVER"
ip link set veth-cli-wan netns "$NS_CLIENT"
ip link set veth-cli-br netns "$NS_CLIENT"
ip link set veth-branch netns "$NS_BRANCH"
ip link set veth-srv-lan netns "$NS_SERVER"
ip link set veth-service netns "$NS_SERVICE"

for namespace in "$NS_SERVER" "$NS_CLIENT" "$NS_BRANCH" "$NS_SERVICE"; do
  ns "$namespace" ip link set lo up
done

ns "$NS_SERVER" ip addr add "$WAN_SERVER_IP" dev veth-srv-wan
ns "$NS_SERVER" ip addr add "$SERVICE_GW_IP" dev veth-srv-lan
ns "$NS_CLIENT" ip addr add "$WAN_CLIENT_IP" dev veth-cli-wan
ns "$NS_CLIENT" ip addr add "$BRANCH_GW_IP" dev veth-cli-br
ns "$NS_BRANCH" ip addr add "$BRANCH_HOST_IP" dev veth-branch
ns "$NS_SERVICE" ip addr add "$SERVICE_HOST_IP" dev veth-service

ns "$NS_SERVER" ip link set veth-srv-wan up
ns "$NS_SERVER" ip link set veth-srv-lan up
ns "$NS_CLIENT" ip link set veth-cli-wan up
ns "$NS_CLIENT" ip link set veth-cli-br up
ns "$NS_BRANCH" ip link set veth-branch up
ns "$NS_SERVICE" ip link set veth-service up

ns "$NS_BRANCH" ip route add default via "$BRANCH_GW_ADDR"
ns "$NS_SERVICE" ip route add default via "$SERVICE_GW_ADDR"

enable_forwarding "$NS_SERVER"
enable_forwarding "$NS_CLIENT"
reset_firewall "$NS_SERVER"
reset_firewall "$NS_CLIENT"

ns "$NS_SERVER" iptables -A FORWARD -i veth-srv-lan -o veth-srv-wan -j ACCEPT
ns "$NS_SERVER" iptables -A FORWARD -i veth-srv-wan -o veth-srv-lan -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -i veth-cli-br -j ACCEPT
ns "$NS_CLIENT" iptables -A FORWARD -o veth-cli-br -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

start_service
write_status topology "Lab ready: $NS_SERVER, $NS_CLIENT, $NS_BRANCH, $NS_SERVICE"
log "Namespace lab is ready."
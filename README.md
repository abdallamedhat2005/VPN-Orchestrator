# VPN Orchestrator

VPN Orchestrator is a Linux-first branch-connectivity lab that deploys and compares WireGuard and OpenVPN inside isolated network namespaces. It proves not just that a tunnel is up, but that routing, forwarding, NAT, firewall policy, and service reachability actually work through the tunnel.

## What this project includes

- Repeatable namespace-based lab topology for server, client, branch host, and protected service.
- WireGuard config generation plus tunnel bring-up/tear-down automation.
- OpenVPN PKI generation with Easy-RSA and routed `tun` deployment.
- Control-plane validation versus data-plane validation.
- Split-tunnel and full-tunnel test modes for both tunnel types.
- Break/fix scenarios to demonstrate false-positive tunnel health.
- Packet capture scripts for encrypted outer traffic and clear inner traffic.
- Simple health dashboard and report collection.
- Troubleshooting checklist and comparative report template.

## Topology

- `vpn-server` namespace: outer `172.31.0.1/24`, service LAN `10.10.0.1/24`
- `vpn-client` namespace: outer `172.31.0.2/24`, branch LAN `192.168.50.1/24`
- `branch-host` namespace: `192.168.50.10/24`
- `service-host` namespace: `10.10.0.10/24`

The service namespace runs a tiny HTTP server so the toolkit can verify real application reachability and not just ICMP.

## Quick start inside your Linux VM

```bash
cd /path/to/Routing
find scripts -type f -name '*.sh' -exec chmod +x {} +
make deps
make setup
make wg-config MODE=split
make wg-up MODE=split
make control TUNNEL=wireguard
make data TUNNEL=wireguard MODE=split
make capture TUNNEL=wireguard
make wg-down
make ovpn-config MODE=full
make ovpn-up MODE=full
make control TUNNEL=openvpn
make data TUNNEL=openvpn MODE=full
make capture TUNNEL=openvpn
make compare
python3 dashboard/health_dashboard.py
```

## Demo flow

1. Build the lab with `make setup`.
2. Bring up WireGuard and prove that handshake plus service traffic both work.
3. Run `./scripts/break_scenarios.sh wireguard allowedips` and show that WireGuard still reports a recent handshake while branch-to-service traffic fails.
4. Repair with `./scripts/repair_scenarios.sh wireguard allowedips` and verify recovery.
5. Repeat with OpenVPN, then break forwarding or route state.
6. Run `make compare` and review the collected report in `reports/`.

## Notes

- This project is intended to run on Linux after you move it into the VM.
- Shell scripts are written with Linux paths and commands; Windows is only being used here as a staging location.
- Routed mode is the default. You can switch between split and full tunnel testing with `MODE=split` or `MODE=full`.
- NAT can be toggled during validation with `make data TUNNEL=wireguard MODE=nat` or `make data TUNNEL=openvpn MODE=nat`.
- The dashboard is a lightweight local HTTP server that reads the latest status files from `state/`.
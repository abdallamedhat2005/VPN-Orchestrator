# Demo Runbook

## Healthy path

1. `make setup`
2. `make wg-config`
3. `make wg-up`
4. `make control TUNNEL=wireguard`
5. `make data TUNNEL=wireguard MODE=split`
6. `make capture TUNNEL=wireguard`
7. `make wg-down`
8. `make ovpn-config`
9. `make ovpn-up`
10. `make control TUNNEL=openvpn`
11. `make data TUNNEL=openvpn MODE=split`
12. `make capture TUNNEL=openvpn`
13. `make compare`

## Failure demo: WireGuard appears up but traffic fails

1. Confirm healthy data path with `make data TUNNEL=wireguard MODE=split`.
2. Run `./scripts/break_scenarios.sh wireguard allowedips`.
3. Run `./scripts/validate_control_plane.sh wireguard` and note that the peer and handshake can still look healthy.
4. Run `./scripts/validate_data_plane.sh wireguard split` and show that HTTP and traceroute fail.
5. Repair with `./scripts/repair_scenarios.sh wireguard allowedips`.
6. Validate again and show recovery.

## Failure demo: OpenVPN control plane exists but branch forwarding is broken

1. Confirm healthy OpenVPN data path.
2. Run `./scripts/break_scenarios.sh openvpn forward`.
3. Show that `tun0` and UDP sockets still exist.
4. Show branch-to-service traffic failure.
5. Repair with `./scripts/repair_scenarios.sh openvpn forward`.
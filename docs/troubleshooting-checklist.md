# Troubleshooting Checklist

- Confirm namespaces exist: `ip netns list`
- Confirm interfaces are up: `ip -n vpn-server addr`, `ip -n vpn-client addr`
- Confirm WireGuard state: `ip netns exec vpn-server wg show`
- Confirm OpenVPN state: `ip netns exec vpn-server ss -ulpn`, `cat output/openvpn/server.status`
- Confirm client routes: `ip netns exec vpn-client ip route`
- Confirm branch host default gateway: `ip netns exec branch-host ip route`
- Confirm service host default gateway: `ip netns exec service-host ip route`
- Confirm forwarding is enabled on server and client: `sysctl net.ipv4.ip_forward`
- Confirm filter rules: `ip netns exec vpn-server iptables -S`
- Confirm NAT rules when testing NAT mode: `ip netns exec vpn-server iptables -t nat -S`
- Confirm the demo service is listening: `ip netns exec service-host ss -ltnp`
- Confirm encrypted traffic on outer interface: `tcpdump -i veth-srv-wan`
- Confirm inner clear traffic on `wg0` or `tun0`: `tcpdump -i wg0` or `tcpdump -i tun0`
- If WireGuard handshakes but service traffic fails, inspect `AllowedIPs` and the client route for `10.10.0.0/24`
- If OpenVPN connects but branch traffic fails, inspect client forwarding and branch subnet route propagation
# Comparative Report Template

## Objective

Compare WireGuard and OpenVPN in a controlled namespace lab for tunnel establishment, route correctness, forwarding, NAT behavior, firewall openings, and application reachability.

## Environment

- Host / VM:
- Kernel version:
- OpenVPN version:
- WireGuard tools version:

## Control-plane observations

### WireGuard

- Peer state:
- Latest handshake:
- Transfer counters:
- Notes:

### OpenVPN

- Server status:
- Client session state:
- UDP socket state:
- Notes:

## Data-plane observations

- Split tunnel result:
- Full tunnel result:
- NAT mode result:
- HTTP service reachability:
- Traceroute path:

## Failure injection

- Failure introduced:
- Control-plane symptom:
- Data-plane symptom:
- Root cause:
- Repair action:
- Recovery proof:

## Packet capture evidence

- Outer capture file:
- Inner capture file:
- Key observation:

## Conclusion

- Which tunnel was easier to troubleshoot:
- Which tunnel was simpler to route correctly:
- Which tunnel recovered fastest:
- Final recommendation:
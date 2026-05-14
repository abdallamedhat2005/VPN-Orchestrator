SHELL := /bin/bash
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))

.PHONY: deps setup teardown wg-config ovpn-config wg-up wg-down ovpn-up ovpn-down control data compare capture report

deps:
	./scripts/install_deps.sh

setup:
	./scripts/setup_lab.sh

teardown:
	./scripts/teardown_lab.sh

wg-config:
	./scripts/generate_wireguard.sh $(MODE)

ovpn-config:
	./scripts/generate_openvpn.sh $(MODE)

wg-up:
	./scripts/up_wireguard.sh $(MODE)

wg-down:
	./scripts/down_wireguard.sh

ovpn-up:
	./scripts/up_openvpn.sh $(MODE)

ovpn-down:
	./scripts/down_openvpn.sh

control:
	./scripts/validate_control_plane.sh $(TUNNEL)

data:
	./scripts/validate_data_plane.sh $(TUNNEL) $(MODE)

compare:
	./scripts/compare_tunnels.sh

capture:
	./scripts/capture_packets.sh $(TUNNEL)

report:
	./scripts/collect_report.sh
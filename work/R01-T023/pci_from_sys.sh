#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

for path in /sys/bus/pci/devices/*; do
    address="${path##*/}"
    address="${address#0000:}"

    vendor=$(cat "$path/vendor")
    device=$(cat "$path/device")

    printf '%s %s:%s\n' "$address" "${vendor#0x}" "${device#0x}"
done

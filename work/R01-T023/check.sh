#!/usr/bin/env bash
set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

lspci -n | awk '{print $1, $3}' | sort > "$tmp/expected"
bash "$dir/pci_from_sys.sh" | sort > "$tmp/actual"

diff -u "$tmp/expected" "$tmp/actual"

echo "PASS: PCI listings match"
echo "Devices verified: $(wc -l < "$tmp/actual")"

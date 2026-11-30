#!/usr/bin/env bash
set -euo pipefail
d=$(dirname "$0")
a=$(sysctl -n kernel.pid_max); b=$(cat /proc/sys/kernel/pid_max)
[[ $a == "$b" ]] || { echo "FAIL: sysctl=$a proc=$b"; exit 1; }
echo "PASS: sysctl -n kernel.pid_max ($a) == /proc/sys/kernel/pid_max ($b)"
shellcheck "$d/limits.sh" && echo "PASS: shellcheck limits.sh"
[[ $(bash "$d/limits.sh" | wc -l) -eq 5 ]] && echo "PASS: limits.sh prints header + 4 limits"
grep -q 'ulimit -u' "$d/../../README.md" && echo "PASS: README updated"

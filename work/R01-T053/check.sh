#!/usr/bin/env bash
set -euo pipefail

if [ ! -r /proc/cpuinfo ]; then
  echo "ERROR: /proc/cpuinfo not readable (Linux required)" >&2
  exit 1
fi

PROC_COUNT="$(grep -c '^processor' /proc/cpuinfo)"
LSCPU_COUNT="$(LC_ALL=C lscpu | awk -F: '/^CPU\(s\):/ {gsub(/[[:space:]]/, "", $2); print $2; exit}')"
NPROC_USABLE="$(nproc)"
NPROC_ALL="$(nproc --all)"

echo "=== CPU Count Summary ==="
echo "/proc/cpuinfo processor count : ${PROC_COUNT}"
echo "lscpu CPU(s)                  : ${LSCPU_COUNT}"
echo "nproc                         : ${NPROC_USABLE}"
echo "nproc --all                   : ${NPROC_ALL}"

if [ -r /sys/fs/cgroup/cpu.max ]; then
  echo "/sys/fs/cgroup/cpu.max        : $(cat /sys/fs/cgroup/cpu.max)"
elif [ -r /sys/fs/cgroup/cpu/cpu.cfs_quota_us ]; then
  echo "cgroup v1 quota/period        : $(cat /sys/fs/cgroup/cpu/cpu.cfs_quota_us) / $(cat /sys/fs/cgroup/cpu/cpu.cfs_period_us)"
else
  echo "cgroup cpu.max                : not present"
fi

if [ "${PROC_COUNT}" -ne "${LSCPU_COUNT}" ]; then
  echo "FAIL: /proc/cpuinfo (${PROC_COUNT}) != lscpu CPU(s) (${LSCPU_COUNT})" >&2
  exit 1
fi
echo "PASS: /proc/cpuinfo processor count matches lscpu CPU(s) (${PROC_COUNT})."

if [ "${NPROC_USABLE}" -le 0 ] || [ "${NPROC_USABLE}" -gt "${NPROC_ALL}" ]; then
  echo "FAIL: unexpected nproc (${NPROC_USABLE}) vs nproc --all (${NPROC_ALL})" >&2
  exit 1
fi
echo "PASS: nproc (${NPROC_USABLE}) <= nproc --all (${NPROC_ALL})."

if command -v strace >/dev/null 2>&1; then
  echo "=== strace -y -e trace=openat lscpu (filtered for /proc and /sys/devices/system/cpu) ==="
  strace -y -e trace=openat lscpu 2>&1 >/dev/null | grep -E '/proc|/sys/devices/system/cpu' | head -n 40 || true
else
  echo "INFO: strace not installed; skipping openat trace"
fi

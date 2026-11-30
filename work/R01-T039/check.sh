#!/usr/bin/env bash
set -euo pipefail
set -m

cleanup() {
  local pids
  pids=$(jobs -p 2>/dev/null || true)
  if [[ -n "$pids" ]]; then
    kill $pids 2>/dev/null || true
    wait $pids 2>/dev/null || true
  fi
}
trap cleanup EXIT

sleep 100 &
sleep 100 &

jobs_output=$(jobs -l)
printf '%s\n' "$jobs_output"

pid_count=$(printf '%s\n' "$jobs_output" | grep -cE '^\[[0-9]+\][+-]?[[:space:]]+[0-9]+')
if [[ "$pid_count" -ne 2 ]]; then
  echo "FAIL: expected 2 PIDs in jobs -l output, got $pid_count" >&2
  exit 1
fi

kill %1 %2 2>/dev/null || true
wait 2>/dev/null || true

echo "PASS: jobs -l listed 2 PIDs and both background jobs were cleaned up."

#!/usr/bin/env bash
set -u

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

failures=0

run_last_check() {
  local label="$1"
  shift
  local out
  if ! out="$("$@" 2>&1)"; then
    echo "FAIL: $label failed: $out"
    failures=$((failures + 1))
    return 0
  fi
  if [ -z "$out" ]; then
    echo "FAIL: $label produced empty output"
    failures=$((failures + 1))
    return 0
  fi
  echo "PASS: $label"
  printf '%s\n' "$out" | sed 's/^/  /'
}

echo "=== Environment ==="
if [ -r /etc/os-release ]; then
  grep -E '^PRETTY_NAME=' /etc/os-release || true
fi
bash --version | head -n 1

echo "=== Required last checks ==="
if command -v last >/dev/null 2>&1; then
  run_last_check "last reboot" last reboot
  run_last_check "last -x" last -x
  run_last_check "last -F -n 5" last -F -n 5
else
  echo "FAIL: last command not found"
  exit 1
fi

echo "=== /var/log/wtmp inspection ==="
WTMP_PATH="/var/log/wtmp"
if [ -e "$WTMP_PATH" ]; then
  if command -v file >/dev/null 2>&1; then
    if file_out="$(file "$WTMP_PATH" 2>&1)"; then
      echo "PASS: file $WTMP_PATH -> $file_out"
    else
      echo "WARN: file $WTMP_PATH could not inspect log: $file_out"
    fi
  else
    echo "INFO: file command not installed; skipping file type check"
  fi

  if command -v utmpdump >/dev/null 2>&1; then
    if [ -r "$WTMP_PATH" ]; then
      dump_out="$(utmpdump "$WTMP_PATH" 2>&1)"
      echo "PASS: utmpdump $WTMP_PATH"
      printf '%s\n' "$dump_out" | head -n 5 | sed 's/^/  /'
    else
      echo "INFO: $WTMP_PATH is not readable by $(id -un); skipping live utmpdump"
    fi

    # Verify binary utmp/wtmp round-trip safely in a temp file without touching /var/log/wtmp.
    sample_wtmp="$TMP_DIR/sample.wtmp"
    if printf '[2] [00000] [~~  ] [reboot  ] [~           ] [6.8.0-generic       ] [0.0.0.0        ] [2026-11-30T18:10:46,000000+00:00]\n' \
      | utmpdump -r > "$sample_wtmp" 2>/dev/null && [ -s "$sample_wtmp" ]; then
      echo "PASS: sample binary wtmp generated in temp directory ($(wc -c < "$sample_wtmp" | tr -d ' ') bytes)"
      if command -v file >/dev/null 2>&1; then
        echo "PASS: file sample.wtmp -> $(file "$sample_wtmp")"
      fi
    fi
  else
    echo "INFO: utmpdump command not installed; skipping binary dump check"
  fi
else
  echo "INFO: $WTMP_PATH not present on this system"
fi

echo "=== Boot-time alternatives ==="
if command -v uptime >/dev/null 2>&1; then
  if uptime_out="$(uptime -s 2>&1)"; then
    if [ -n "$uptime_out" ]; then
      echo "PASS: uptime -s -> $uptime_out"
    else
      echo "FAIL: uptime -s produced empty output"
      failures=$((failures + 1))
    fi
  else
    echo "INFO: uptime -s unsupported on this platform: $uptime_out"
  fi
else
  echo "INFO: uptime command not found"
fi

if command -v who >/dev/null 2>&1; then
  if who_out="$(who -b 2>&1)"; then
    if [ -n "$who_out" ]; then
      echo "PASS: who -b -> $who_out"
    else
      echo "FAIL: who -b produced empty output (no boot record found)"
      failures=$((failures + 1))
    fi
  else
    echo "FAIL: who -b failed: $who_out"
    failures=$((failures + 1))
  fi
else
  echo "INFO: who command not found"
fi

if command -v journalctl >/dev/null 2>&1; then
  if j_out="$(journalctl --list-boots 2>&1)"; then
    echo "PASS: journalctl --list-boots"
    printf '%s\n' "$j_out" | head -n 5 | sed 's/^/  /'
  else
    echo "INFO: journalctl --list-boots unavailable in this environment: $j_out"
  fi
else
  echo "INFO: journalctl not installed; skipping systemd boot list"
fi

if [ "$failures" -ne 0 ]; then
  echo "R01-T059 checks failed ($failures error(s))."
  exit 1
fi

echo "All R01-T059 checks completed."

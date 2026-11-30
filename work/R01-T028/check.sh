#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
README_FILE="$SCRIPT_DIR/../../README.md"

echo "=== Running R01-T028 Automated Checks ==="
echo "Platform: $(uname -s) $(uname -m)"
echo "Bash version: $BASH_VERSION"

# Prioritize GNU who (coreutils) if available, fallback to system who
if command -v gwho >/dev/null 2>&1; then
    WHO_BIN="gwho"
elif [ -x "/opt/homebrew/bin/gwho" ]; then
    WHO_BIN="/opt/homebrew/bin/gwho"
else
    WHO_BIN="who"
fi

echo "Using who executable: $WHO_BIN"

echo "--- 1. Testing 'who' ---"
"$WHO_BIN" || true

echo "--- 2. Testing 'who -b' (boot time) ---"
"$WHO_BIN" -b

echo "--- 3. Testing 'who -q' (quick count) ---"
"$WHO_BIN" -q

echo "--- 4. Testing 'who -u' (users with idle time) ---"
"$WHO_BIN" -u || true

echo "--- 5. Testing 'who -H' (headers) ---"
"$WHO_BIN" -H || true

echo "--- 6. Testing 'who -a' (all) ---"
"$WHO_BIN" -a

echo "--- 7. Comparing who -b with uptime ---"
who_boot="$("$WHO_BIN" -b 2>/dev/null || true)"
echo "who -b reports: $who_boot"
if uptime -s >/dev/null 2>&1; then
    echo "uptime -s reports: $(uptime -s)"
elif command -v sysctl >/dev/null 2>&1; then
    echo "sysctl boottime reports: $(sysctl -n kern.boottime 2>/dev/null || true)"
fi

echo "--- 8. Verifying README.md L2428 entry ---"
if ! grep -q 'who -b' "$README_FILE"; then
    echo "FAIL: README.md does not contain 'who -b'"
    exit 1
fi

if ! grep -q 'who -q' "$README_FILE"; then
    echo "FAIL: README.md does not contain 'who -q'"
    exit 1
fi
echo "PASS: README.md contains both 'who -b' and 'who -q' examples."

echo "✅ All R01-T028 checks passed successfully!"

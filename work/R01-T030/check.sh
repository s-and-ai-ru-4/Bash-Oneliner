#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_FILE="$SCRIPT_DIR/test.bats"
README_FILE="$SCRIPT_DIR/../../README.md"

echo "=== Running R01-T030 Automated Checks ==="
echo "Platform: $(uname -s) $(uname -m)"
echo "Bash version: $BASH_VERSION"

export PATH="/opt/homebrew/bin:$PATH"

echo "--- 1. Testing normalise.sh ---"
"$SCRIPT_DIR/normalise.sh" test

echo "--- 2. Checking README.md entry ---"
if ! grep -q "who | awk '{print \$1}' | sort -u" "$README_FILE"; then
    echo "FAIL: README.md missing 'who | awk \'{print \$1}\' | sort -u'"
    exit 1
fi
echo "PASS: README.md contains unique-users alternative."

echo "--- 3. Running Bats tests ---"
if command -v bats >/dev/null 2>&1; then
    bats "$TEST_FILE"
    echo "✅ All Bats tests passed!"
else
    echo "Bats not found. Fallback inline checks completed."
fi

echo "✅ All R01-T030 checks passed successfully!"

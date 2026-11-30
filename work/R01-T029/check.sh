#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_FILE="$SCRIPT_DIR/test.bats"
README_FILE="$SCRIPT_DIR/../../README.md"
FIXTURE_DIR="$SCRIPT_DIR/fixture"

echo "=== Running R01-T029 Automated Checks ==="
echo "Platform: $(uname -s) $(uname -m)"
echo "Bash version: $BASH_VERSION"

# Prioritize Homebrew bin paths
export PATH="/opt/homebrew/bin:$PATH"

if command -v bats >/dev/null 2>&1; then
    echo "Running Bats tests via $(command -v bats)..."
    bats "$TEST_FILE"
    echo "✅ All Bats tests passed!"
else
    echo "Bats not found. Running inline checks..."
    
    # 1. Test count_files.sh
    res="$("$SCRIPT_DIR/count_files.sh" "$FIXTURE_DIR")"
    if [ "$res" != "4" ]; then
        echo "FAIL: count_files.sh returned '$res', expected '4'"
        exit 1
    fi
    echo "PASS: count_files.sh correctly returned 4"

    # 2. Check README heading
    if ! grep -q '##### Count lines in each file' "$README_FILE"; then
        echo "FAIL: README.md does not have '##### Count lines in each file'"
        exit 1
    fi
    echo "PASS: README.md heading renamed"

    # 3. Check README new entry
    if ! grep -q 'find . -maxdepth 1 -type f | wc -l' "$README_FILE"; then
        echo "FAIL: README.md missing 'find . -maxdepth 1 -type f | wc -l'"
        exit 1
    fi
    echo "PASS: README.md has correct file counting command"

    echo "✅ All fallback checks passed!"
fi

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_FILE="$SCRIPT_DIR/test.bats"

echo "=== Running R01-T033 Automated Checks ==="
echo "Platform: $(uname -s) $(uname -m)"
echo "Bash version: $BASH_VERSION"

# Prioritize Homebrew bin paths for gawk, mawk, bats
export PATH="/opt/homebrew/bin:$PATH"

if command -v bats >/dev/null 2>&1; then
    echo "Running Bats tests via $(command -v bats)..."
    bats "$TEST_FILE"
    echo "✅ All Bats tests passed!"
else
    echo "Bats not found. Running inline checks..."
    
    AWK_SCRIPT='{while (match($0, /[0-9]+\.[0-9]+/)){
        printf "%s%.2f", substr($0,0,RSTART-1),substr($0,RSTART,RLENGTH)
        $0=substr($0, RSTART+RLENGTH)
    }
    print
    }'

    for awk_cmd in gawk mawk awk; do
        if command -v "$awk_cmd" >/dev/null 2>&1; then
            echo "Testing with $awk_cmd..."
            out="$(printf '%s\n' 'pi=3.14159 e=2.71828 n=42 v=[1[2' | "$awk_cmd" "$AWK_SCRIPT")"
            if [[ "$out" != "pi=3.14 e=2.72 n=42 v=[1[2" ]]; then
                echo "FAIL: $awk_cmd output mismatch: $out"
                exit 1
            fi
            echo "PASS: $awk_cmd fixture test"
        fi
    done

    echo "✅ All fallback checks passed!"
fi

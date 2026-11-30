#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TASK_DIR="$ROOT_DIR/work/R01-T042"
POSIX_AWK_SCRIPT="$TASK_DIR/sort_row.awk"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

require_cmd() {
    command -v "$1" >/dev/null 2>&1 || fail "missing required command: $1"
}

# Use GNU cat -A if supported, otherwise BSD cat -vet (identical ^I / $ output).
show_nonprinting() {
    if printf 'a\tb\n' | cat -A >/dev/null 2>&1; then
        cat -A
    else
        cat -vet
    fi
}

require_cmd gawk
require_cmd mawk
require_cmd tr
require_cmd sort
require_cmd paste
require_cmd sed

ORIG_GAWK_CMD=' {split( $0, a, "\t" ); asort( a ); for( i = 1; i <= length(a); i++ ) printf( "%s\t", a[i] ); printf( "\n" ); }'
SINGLE_ROW=$'1\t40\t35\t12\t23'

echo "=== 1. Check original command on gawk (trailing tab via cat -A / cat -vet) ==="
gawk_single_vis="$(printf '%s\n' "$SINGLE_ROW" | gawk "$ORIG_GAWK_CMD" | show_nonprinting)"
echo "gawk visible: $gawk_single_vis"
[ "$gawk_single_vis" = '1^I12^I23^I35^I40^I$' ] || fail "unexpected gawk single-row output: $gawk_single_vis"

echo "=== 2. Check original command fails on mawk (and busybox awk if installed) ==="
set +e
mawk_err="$(printf '%s\n' "$SINGLE_ROW" | mawk "$ORIG_GAWK_CMD" 2>&1)"
mawk_rc=$?
set -e
echo "mawk (exit $mawk_rc): $mawk_err"
[ "$mawk_rc" -ne 0 ] || fail "expected mawk to fail on asort"

if command -v busybox >/dev/null 2>&1; then
    set +e
    bb_err="$(printf '%s\n' "$SINGLE_ROW" | busybox awk "$ORIG_GAWK_CMD" 2>&1)"
    bb_rc=$?
    set -e
    echo "busybox awk (exit $bb_rc): $bb_err"
    [ "$bb_rc" -ne 0 ] || fail "expected busybox awk to fail on asort"
else
    echo "busybox: not installed on host (verified separately in Alpine Linux container)"
fi

echo "=== 3. Verify 3 test rows match across gawk (normalized) and both portable versions ==="
TEST_ROWS="$(printf '1\t40\t35\t12\t23\n100\t20\t3\t12\t1\n-5\t10\t0\t10\t-12\n')"
EXPECTED="$(printf '1\t12\t23\t35\t40\n1\t3\t12\t20\t100\n-12\t-5\t0\t10\t10\n')"

# Original gawk output has a trailing tab on each line; strip it per our decision.
gawk_norm="$(printf '%s\n' "$TEST_ROWS" | gawk "$ORIG_GAWK_CMD" | sed 's/\t$//')"
[ "$gawk_norm" = "$EXPECTED" ] || fail "normalized gawk output mismatch"

# Portable version 1: POSIX awk insertion sort across all available awk engines.
for engine in gawk mawk awk; do
    if command -v "$engine" >/dev/null 2>&1; then
        out="$("$engine" -f "$POSIX_AWK_SCRIPT" <<< "$TEST_ROWS")"
        [ "$out" = "$EXPECTED" ] || fail "POSIX awk ($engine) output mismatch: $out"
        echo "PASS: POSIX awk insertion sort on $engine"
    fi
done

if command -v busybox >/dev/null 2>&1; then
    out_bb="$(printf '%s\n' "$TEST_ROWS" | busybox awk -f "$POSIX_AWK_SCRIPT")"
    [ "$out_bb" = "$EXPECTED" ] || fail "POSIX awk (busybox) output mismatch: $out_bb"
    echo "PASS: POSIX awk insertion sort on busybox awk"
fi

# Portable version 2: tr '\t' '\n' | sort -n | paste -sd '\t' - (applied per row).
out_pipe="$(
    while IFS= read -r row; do
        printf '%s\n' "$row" | tr '\t' '\n' | sort -n | paste -sd '\t' -
    done <<< "$TEST_ROWS"
)"
[ "$out_pipe" = "$EXPECTED" ] || fail "tr|sort|paste pipeline output mismatch: $out_pipe"
echo "PASS: tr | sort -n | paste -sd '\t' - matches normalized gawk for all 3 rows"

echo "=== 4. Check README.md entry ==="
grep -q "Requires GNU awk" "$ROOT_DIR/README.md" || fail "README.md missing GNU awk comment"
grep -q "tr '\\\\t' '\\\\n' | sort -n | paste -sd '\\\\t'" "$ROOT_DIR/README.md" || fail "README.md missing portable pipeline alternative"
echo "PASS: README.md contains GNU-only comment and portable alternative"

echo "ALL CHECKS PASSED"

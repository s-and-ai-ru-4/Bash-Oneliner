#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/classA.txt" <<'ROSTER'
Ava
Ben
Chloe
Mia
Noah
ROSTER

cat > "$tmp/classB.txt" <<'ROSTER'
Ben
Ella
Mia
Owen
ROSTER

assert_output() {
    local description="$1"
    local expected="$2"
    shift 2
    local actual
    actual="$("$@")"
    if [[ "$actual" != "$expected" ]]; then
        printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$description" "$expected" "$actual" >&2
        exit 1
    fi
    printf 'PASS: %s\n' "$description"
}

assert_output 'default comm columns' $'Ava\n\t\tBen\nChloe\n\tElla\n\t\tMia\nNoah\n\tOwen' comm "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'comm -1 suppresses Class A-only column' $'\tBen\nElla\n\tMia\nOwen' comm -1 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'comm -2 suppresses Class B-only column' $'Ava\n\tBen\nChloe\n\tMia\nNoah' comm -2 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'comm -3 suppresses common column' $'Ava\nChloe\n\tElla\nNoah\n\tOwen' comm -3 "$tmp/classA.txt" "$tmp/classB.txt"

# Five exercise questions and their reference answers.
assert_output 'Q1: names in both classes' $'Ben\nMia' comm -12 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'Q2: names only in Class A' $'Ava\nChloe\nNoah' comm -23 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'Q3: names only in Class B' $'Ella\nOwen' comm -13 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'Q4: names in exactly one class' $'Ava\nChloe\n\tElla\nNoah\n\tOwen' comm -3 "$tmp/classA.txt" "$tmp/classB.txt"
assert_output 'Q5: count of names in both classes' '2' bash -c 'comm -12 "$1" "$2" | wc -l | tr -d " "' _ "$tmp/classA.txt" "$tmp/classB.txt"

# Demonstrate GNU comm's warning for unsorted input, then verify the sort -u fix.
printf 'Ben\nAva\n' > "$tmp/unsortedA.txt"
printf 'Ava\nBen\n' > "$tmp/sortedB.txt"
comm "$tmp/unsortedA.txt" "$tmp/sortedB.txt" > "$tmp/unsorted.out" 2> "$tmp/unsorted.err" || true
if ! grep -Fq 'file 1 is not in sorted order' "$tmp/unsorted.err"; then
    echo 'FAIL: expected GNU comm sorted-input warning was not found.' >&2
    cat "$tmp/unsorted.err" >&2
    exit 1
fi
printf 'PASS: unsorted input produces the expected GNU comm warning.\n'

sort -u "$tmp/unsortedA.txt" > "$tmp/fixedA.txt"
sort -u "$tmp/sortedB.txt" > "$tmp/fixedB.txt"
assert_output 'sort -u fixes input before comm' $'Ava\nBen' comm -12 "$tmp/fixedA.txt" "$tmp/fixedB.txt"

echo 'All R01-T057 checks passed.'

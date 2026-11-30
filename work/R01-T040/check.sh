#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"

# 1. Verify NR/FNR output on fileA and fileB
actual_nr_fnr="$(cd "$DIR" && awk '{print FILENAME, NR, FNR, $0}' fileA fileB)"
expected_nr_fnr="$(printf 'fileA 1 1 a\nfileA 2 2 b\nfileA 3 3 c\nfileB 4 1 d\nfileB 5 2 e')"
diff -u <(printf '%s\n' "$expected_nr_fnr") <(printf '%s\n' "$actual_nr_fnr")

# 2. Verify join (lines of B whose $1 appears in A)
awk 'NR==FNR{seen[$1];next} $1 in seen' "$DIR/rosterA.txt" "$DIR/rosterB.txt" \
  | diff -u "$DIR/expected_join.txt" -

# 3. Verify anti-join (lines of B whose $1 does not appear in A)
awk 'NR==FNR{seen[$1];next} !($1 in seen)' "$DIR/rosterA.txt" "$DIR/rosterB.txt" \
  | diff -u "$DIR/expected_antijoin.txt" -

echo "All R01-T040 checks passed."

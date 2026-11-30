#!/usr/bin/env bats
# Property tests for `shuf -n`: output is random, but these must ALWAYS hold.

setup() {
  F="$BATS_TEST_DIRNAME/fixtures"
}

@test "fixtures have the expected shape" {
  [ "$(wc -l < "$F/unique_1000.txt")" -eq 1000 ]
  [ "$(sort -u "$F/unique_1000.txt" | wc -l)" -eq 1000 ]
  [ "$(wc -l < "$F/unique_50.txt")" -eq 50 ]
  [ "$(wc -l < "$F/dups_1000.txt")" -eq 1000 ]
  [ "$(sort -u "$F/dups_1000.txt" | wc -l)" -lt 1000 ]
}

@test "-n 100 gives exactly 100 lines from a 1000-line file" {
  [ "$(shuf -n 100 "$F/unique_1000.txt" | wc -l)" -eq 100 ]
}

@test "-n 100 on a 50-line file gives all 50 lines (no padding)" {
  out=$(shuf -n 100 "$F/unique_50.txt")
  [ "$(wc -l <<<"$out")" -eq 50 ]
  diff <(sort <<<"$out") <(sort "$F/unique_50.txt")
}

@test "every output line exists in the input" {
  for f in unique_1000 dups_1000; do
    # grep -vxFf prints output lines NOT found in the input; must be empty
    run bash -c "shuf -n 100 '$F/$f.txt' | grep -vxFf '$F/$f.txt'"
    [ -z "$output" ]
  done
}

@test "no line appears twice for unique input" {
  [ -z "$(shuf -n 100 "$F/unique_1000.txt" | sort | uniq -d)" ]
}

@test "duplicates in the output never exceed duplicates in the input" {
  # shuf picks input LINES without replacement, so a value can repeat at most as often as in the input
  run bash -c "comm -23 <(shuf -n 1000 '$F/dups_1000.txt' | sort) <(sort '$F/dups_1000.txt')"
  [ -z "$output" ]
}

@test "-r allows repeats: -n 2000 on 50 lines must repeat" {
  out=$(shuf -r -n 2000 "$F/unique_50.txt")
  [ "$(wc -l <<<"$out")" -eq 2000 ]
  [ -n "$(sort <<<"$out" | uniq -d)" ]
}

@test "--random-source makes output reproducible" {
  a=$(shuf -n 100 --random-source="$F/unique_1000.txt" "$F/unique_1000.txt")
  b=$(shuf -n 100 --random-source="$F/unique_1000.txt" "$F/unique_1000.txt")
  [ "$a" = "$b" ]
}

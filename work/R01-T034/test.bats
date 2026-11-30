#!/usr/bin/env bats

setup() {
  fixture="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)/fixture.txt"
  expected="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)/expected.txt"
}

@test "A.*B misses the line where B comes first" {
  run grep 'A.*B' "$fixture"
  [ "$status" -eq 0 ]
  [ "$output" = $'A then B\nAB' ]
  ! grep -Fxq 'B then A' <<<"$output"
}

@test "grep pipeline, awk, and PCRE lookahead return the same three lines" {
  run bash -c 'grep A "$1" | grep B' _ "$fixture"
  [ "$status" -eq 0 ]
  [ "$output" = "$(cat "$expected")" ]

  run awk '/A/ && /B/' "$fixture"
  [ "$status" -eq 0 ]
  [ "$output" = "$(cat "$expected")" ]

  run grep -P '^(?=.*A)(?=.*B)' "$fixture"
  [ "$status" -eq 0 ]
  [ "$output" = "$(cat "$expected")" ]
}

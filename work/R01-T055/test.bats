#!/usr/bin/env bats

setup() {
  if command -v gsed >/dev/null 2>&1; then
    GNU_SED="gsed"
  else
    GNU_SED="sed"
  fi
  FIXTURE_10="$(mktemp)"
  FIXTURE_SHORT="$(mktemp)"
  seq 10 > "${FIXTURE_10}"
  seq 2 > "${FIXTURE_SHORT}"
}

teardown() {
  rm -f "${FIXTURE_10}" "${FIXTURE_SHORT}"
}

@test "GNU sed 0~3p prints lines 3, 6, 9" {
  run "${GNU_SED}" -n '0~3p' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'3\n6\n9' ]
}

@test "awk NR%3==0 matches GNU sed 0~3p" {
  run awk 'NR%3==0' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'3\n6\n9' ]
}

@test "GNU sed 1~3p prints lines 1, 4, 7, 10" {
  run "${GNU_SED}" -n '1~3p' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'1\n4\n7\n10' ]
}

@test "awk NR%3==1 matches GNU sed 1~3p" {
  run awk 'NR%3==1' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'1\n4\n7\n10' ]
}

@test "GNU sed 0~1p prints all 10 lines" {
  run "${GNU_SED}" -n '0~1p' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = "$(seq 10)" ]
}

@test "awk NR%1==0 matches GNU sed 0~1p" {
  run awk 'NR%1==0' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = "$(seq 10)" ]
}

@test "GNU sed 5~3p prints lines 5, 8" {
  run "${GNU_SED}" -n '5~3p' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'5\n8' ]
}

@test "awk NR>=5 && (NR-5)%3==0 matches GNU sed 5~3p" {
  run awk 'NR>=5 && (NR-5)%3==0' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = $'5\n8' ]
}

@test "GNU sed 2~0p (step=0) prints only line 2" {
  run "${GNU_SED}" -n '2~0p' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = "2" ]
}

@test "awk NR==2 matches GNU sed 2~0p" {
  run awk 'NR==2' "${FIXTURE_10}"
  [ "$status" -eq 0 ]
  [ "$output" = "2" ]
}

@test "File shorter than step (seq 2 with 0~3p and awk NR%3==0) prints nothing" {
  run "${GNU_SED}" -n '0~3p' "${FIXTURE_SHORT}"
  [ "$status" -eq 0 ]
  [ "$output" = "" ]

  run awk 'NR%3==0' "${FIXTURE_SHORT}"
  [ "$status" -eq 0 ]
  [ "$output" = "" ]
}

@test "File shorter than step (seq 2 with 1~3p and awk NR%3==1) prints line 1" {
  run "${GNU_SED}" -n '1~3p' "${FIXTURE_SHORT}"
  [ "$status" -eq 0 ]
  [ "$output" = "1" ]

  run awk 'NR%3==1' "${FIXTURE_SHORT}"
  [ "$status" -eq 0 ]
  [ "$output" = "1" ]
}

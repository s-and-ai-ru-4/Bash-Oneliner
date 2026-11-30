#!/usr/bin/env bats

setup() {
  TEST_ROOT="$(mktemp -d)"
  mkdir -p "$TEST_ROOT/sandbox"
  cd "$TEST_ROOT/sandbox"

  # Create .mso fixtures with exact byte sizes.
  for spec in "empty:0" "ten:10" "seventy_three:73" "seventy_four:74" "seventy_five:75" "two_thousand:2000"; do
    name="${spec%%:*}"
    size="${spec##*:}"
    head -c "$size" /dev/zero > "$name.mso"
  done
}

teardown() {
  rm -rf "$TEST_ROOT"
}

@test "dry run lists only the 0, 10 and 73 byte files" {
  run find . -type f -name '*.mso' -size -74c -print
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf './empty.mso\n./seventy_three.mso\n./ten.mso')" ] || {
    # find traversal order is not guaranteed, so compare sorted output.
    [ "$(printf '%s\n' "$output" | sort)" = "$(printf './empty.mso\n./ten.mso\n./seventy_three.mso' | sort)" ]
  }
}

@test "-size -1k matches only the empty file" {
  run find . -name '*.mso' -size -1k -printf '%f\n'
  [ "$status" -eq 0 ]
  [ "$output" = "empty.mso" ]
}

@test "-size -1024c matches files from 0 through 1023 bytes" {
  run find . -name '*.mso' -size -1024c -printf '%f\n'
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | sort)" = "$(printf 'empty.mso\nten.mso\nseventy_four.mso\nseventy_three.mso\nseventy_five.mso' | sort)" ] || {
    # 74 and 75 byte files are included too; both are below 1024 bytes.
    [ "$(printf '%s\n' "$output" | sort)" = "$(printf 'empty.mso\nseventy_four.mso\nseventy_five.mso\nseventy_three.mso\nten.mso' | sort)" ]
  }
}

@test "correct delete expression removes only files under 74 bytes" {
  run find . -type f -name '*.mso' -size -74c -print
  [ "$status" -eq 0 ]
  run find . -type f -name '*.mso' -size -74c -delete
  [ "$status" -eq 0 ]

  [ ! -e empty.mso ]
  [ ! -e ten.mso ]
  [ ! -e seventy_three.mso ]
  [ -e seventy_four.mso ]
  [ -e seventy_five.mso ]
  [ -e two_thousand.mso ]
}

@test "wrong option order is contained inside this disposable sandbox" {
  # Demonstrate the pitfall safely: -delete is an action that evaluates
  # before the later -name test, so it deletes every visited file, including non-.mso files.
  # Only disposable fixture files created in this temp sandbox exist in this directory.
  touch non_mso.txt
  run find . -delete -name '*.mso'
  # find may return non-zero because it also attempts to delete the sandbox root (.).
  # The important result is that all fixture files (including non-.mso) were removed.
  [ ! -e non_mso.txt ]
  [ ! -e empty.mso ]
  [ ! -e ten.mso ]
  [ ! -e seventy_three.mso ]
  [ ! -e seventy_four.mso ]
  [ ! -e seventy_five.mso ]
  [ ! -e two_thousand.mso ]
}

@test "-type f skips directories named *.mso during print and delete" {
  mkdir dir.mso
  run find . -name '*.mso' -print
  [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -qx './dir.mso'

  run find . -type f -name '*.mso' -size -74c -print
  [ "$status" -eq 0 ]
  ! printf '%s\n' "$output" | grep -qx './dir.mso'

  run find . -type f -name '*.mso' -size -74c -delete
  [ "$status" -eq 0 ]
  [ -d dir.mso ]
  [ ! -e empty.mso ]
  [ ! -e ten.mso ]
  [ ! -e seventy_three.mso ]
  [ -e seventy_four.mso ]
}

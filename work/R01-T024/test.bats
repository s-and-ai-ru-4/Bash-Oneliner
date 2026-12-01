#!/usr/bin/env bats

setup() {
    script="$BATS_TEST_DIRNAME/fetch.sh"
    base="https://raw.githubusercontent.com/onceupon/Bash-Oneliner/master"
    out="$BATS_TEST_TMPDIR/output.txt"
}

@test "Valid URL creates a non-empty file" {
    run "$script" "$base/LICENSE" "$out"
    [ "$status" -eq 0 ]
    [ -s "$out" ]
}

@test "Invalid URL fails without leaving an output file" {
    run "$script" "$base/does-not-exist" "$out"
    [ "$status" -ne 0 ]
    [ ! -e "$out" ]
}

@test "Failed download preserves an existing file" {
    echo "original content" > "$out"
    run "$script" "$base/does-not-exist" "$out"
    [ "$status" -ne 0 ]
    [ "$(cat "$out")" = "original content" ]
}

@test "Failed download removes temporary files" {
    run "$script" "$base/does-not-exist" "$out"
    [ "$status" -ne 0 ]
    [ -z "$(find "$BATS_TEST_TMPDIR" -name 'output.txt.tmp.*' -print)" ]
}

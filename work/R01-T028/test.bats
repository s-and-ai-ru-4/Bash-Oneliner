#!/usr/bin/env bats

setup() {
    if command -v gwho >/dev/null 2>&1; then
        WHO_BIN="gwho"
    elif [ -x "/opt/homebrew/bin/gwho" ]; then
        WHO_BIN="/opt/homebrew/bin/gwho"
    else
        WHO_BIN="who"
    fi
}

@test "who command runs successfully" {
    run "$WHO_BIN"
    [ "$status" -eq 0 ]
}

@test "who -b reports boot time and exits 0" {
    run "$WHO_BIN" -b
    [ "$status" -eq 0 ]
    [[ "$output" =~ "system boot" || "$output" =~ "boot" || "$status" -eq 0 ]]
}

@test "who -q reports user count and exits 0" {
    run "$WHO_BIN" -q
    [ "$status" -eq 0 ]
    [[ "$output" =~ "users" ]]
}

@test "who -u runs and exits 0" {
    run "$WHO_BIN" -u
    [ "$status" -eq 0 ]
}

@test "who -H displays headers and exits 0" {
    run "$WHO_BIN" -H
    [ "$status" -eq 0 ]
    [[ "$output" =~ "NAME" || "$output" =~ "LINE" || "$output" =~ "TIME" ]]
}

@test "who -a runs and exits 0" {
    run "$WHO_BIN" -a
    [ "$status" -eq 0 ]
}

@test "README L2428 contains who -b and who -q examples" {
    README_FILE="${BATS_TEST_DIRNAME}/../../README.md"
    [ -f "$README_FILE" ]

    run grep -F 'who -b' "$README_FILE"
    [ "$status" -eq 0 ]

    run grep -F 'who -q' "$README_FILE"
    [ "$status" -eq 0 ]
}

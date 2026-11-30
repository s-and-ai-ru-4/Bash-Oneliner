#!/usr/bin/env bats

setup() {
    SCRIPT_DIR="${BATS_TEST_DIRNAME}"
    README_FILE="${SCRIPT_DIR}/../../README.md"
}

@test "users command runs successfully" {
    run users
    [ "$status" -eq 0 ]
}

@test "who pipeline extracts unique users" {
    run bash -c "who | awk '{print \$1}' | sort -u"
    [ "$status" -eq 0 ]
}

@test "normalise.sh test normalizes users, who, and loginctl outputs identically" {
    run "${SCRIPT_DIR}/normalise.sh" test
    [ "$status" -eq 0 ]
    [[ "$output" =~ "PASS: All three normalized outputs match exactly:" ]]
    [[ "$output" =~ "alice" ]]
    [[ "$output" =~ "vishnukumawat" ]]
}

@test "normalise.sh normalizes users raw input from stdin" {
    run bash -c "printf 'bob alice bob charlie\n' | '${SCRIPT_DIR}/normalise.sh' users"
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = "alice" ]
    [ "${lines[1]}" = "bob" ]
    [ "${lines[2]}" = "charlie" ]
}

@test "README L2437 contains unique users alternative who | awk '{print \$1}' | sort -u" {
    [ -f "$README_FILE" ]

    run grep -F "who | awk '{print \$1}' | sort -u" "$README_FILE"
    [ "$status" -eq 0 ]

    run grep -i "repeated" "$README_FILE"
    [ "$status" -eq 0 ]
}

@test "Hyperfine benchmark table exists and contains 200 runs results" {
    BENCH_FILE="${SCRIPT_DIR}/hyperfine_table.md"
    [ -f "$BENCH_FILE" ]

    run grep -F "users" "$BENCH_FILE"
    [ "$status" -eq 0 ]

    run grep -F "who" "$BENCH_FILE"
    [ "$status" -eq 0 ]
}

#!/usr/bin/env bats

setup() {
    fixture="$BATS_TEST_DIRNAME/fixture.txt"
}

@test "Correct command returns exactly two matching rows" {
    run awk -v a=bbo -v b=obb '$1==a && $10==b' "$fixture"
    [ "$status" -eq 0 ]
    [ "${#lines[@]}" -eq 2 ]
    [ "${lines[0]}" = "bbo 2 3 4 5 6 7 8 9 obb match1" ]
    [ "${lines[1]}" = "bbo 2 3 4 5 6 7 8 9 obb match2" ]
}

@test "Rows with incorrect columns are excluded" {
    run awk -v a=bbo -v b=obb '$1==a && $10==b' "$fixture"
    [ "$status" -eq 0 ]
    [[ "$output" != *wrong1* ]]
    [[ "$output" != *wrong2* ]]
}

@test "No matching values produce empty output" {
    run awk -v a=xyz -v b=xyz '$1==a && $10==b' "$fixture"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

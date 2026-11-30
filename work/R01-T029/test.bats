#!/usr/bin/env bats

setup() {
    FIXTURE_DIR="${BATS_TEST_DIRNAME}/fixture"
}

@test "README command prints line count per file instead of file count" {
    cd "$FIXTURE_DIR"
    run bash -c "ls | xargs -n1 wc -l"
    # Even if errors occur on directory or space-separated files, it prints line counts
    [[ "$output" =~ "2 file_2lines.txt" ]]
    [[ "$output" =~ "5 file_5lines.txt" ]]
    [[ "$output" =~ "0 file_empty.txt" ]]
}

@test "README command fails on filenames with spaces ('my notes.txt')" {
    cd "$FIXTURE_DIR"
    run bash -c "ls | xargs -n1 wc -l"
    # xargs word-splits 'my notes.txt' into 'my' and 'notes.txt'
    [[ "$output" =~ "my" ]]
    [[ "$output" =~ "No such file or directory" ]]
    [[ "$output" =~ "notes.txt" ]]
}

@test "README command fails on directories in listing ('subdir')" {
    cd "$FIXTURE_DIR"
    run bash -c "ls | xargs -n1 wc -l"
    [[ "$output" =~ "subdir" ]]
    [[ "$output" =~ "Is a directory" ]]
}

@test "count_files.sh returns 4 for the fixture" {
    run "${BATS_TEST_DIRNAME}/count_files.sh" "$FIXTURE_DIR"
    [ "$status" -eq 0 ]
    [ "$output" = "4" ]
}

@test "count_files command via find and wc -l counts exactly 4 regular files" {
    cd "$FIXTURE_DIR"
    run bash -c "find . -maxdepth 1 -type f | wc -l | tr -d ' '"
    [ "$status" -eq 0 ]
    [ "$output" = "4" ]
}

@test "README has heading renamed to 'Count lines in each file'" {
    README_FILE="${BATS_TEST_DIRNAME}/../../README.md"
    [ -f "$README_FILE" ]

    run grep -F '##### Count lines in each file' "$README_FILE"
    [ "$status" -eq 0 ]
}

@test "README has a correct 'count files' entry using find" {
    README_FILE="${BATS_TEST_DIRNAME}/../../README.md"
    [ -f "$README_FILE" ]

    run grep -F 'find . -maxdepth 1 -type f | wc -l' "$README_FILE"
    [ "$status" -eq 0 ]
}

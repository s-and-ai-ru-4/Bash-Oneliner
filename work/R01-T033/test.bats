#!/usr/bin/env bats

setup() {
    # Determine which awk implementations are available
    AWK_BINS=()
    if command -v gawk >/dev/null 2>&1; then
        AWK_BINS+=("$(command -v gawk)")
    elif [ -x "/opt/homebrew/bin/gawk" ]; then
        AWK_BINS+=("/opt/homebrew/bin/gawk")
    fi

    if command -v mawk >/dev/null 2>&1; then
        AWK_BINS+=("$(command -v mawk)")
    elif [ -x "/opt/homebrew/bin/mawk" ]; then
        AWK_BINS+=("/opt/homebrew/bin/mawk")
    fi

    if [ ${#AWK_BINS[@]} -eq 0 ]; then
        AWK_BINS+=("$(command -v awk)")
    fi

    # Fixed awk script
    AWK_SCRIPT='{while (match($0, /[0-9]+\.[0-9]+/)){
    printf "%s%.2f", substr($0,0,RSTART-1),substr($0,RSTART,RLENGTH)
    $0=substr($0, RSTART+RLENGTH)
}
print
}'
}

@test "Fixed program rounds fixture 'pi=3.14159 e=2.71828 n=42 v=[1[2' correctly across awk engines" {
    input="pi=3.14159 e=2.71828 n=42 v=[1[2"
    expected="pi=3.14 e=2.72 n=42 v=[1[2"

    for awk_cmd in "${AWK_BINS[@]}"; do
        run bash -c "printf '%s\n' '$input' | '$awk_cmd' '$AWK_SCRIPT'"
        [ "$status" -eq 0 ]
        [ "$output" = "$expected" ]
    done
}

@test "Fixed program leaves lines with no numbers unchanged" {
    input="no numbers on this line at all"
    expected="no numbers on this line at all"

    for awk_cmd in "${AWK_BINS[@]}"; do
        run bash -c "printf '%s\n' '$input' | '$awk_cmd' '$AWK_SCRIPT'"
        [ "$status" -eq 0 ]
        [ "$output" = "$expected" ]
    done
}

@test "Fixed program handles number at the start of the line" {
    input="3.14159 is the value of pi"
    expected="3.14 is the value of pi"

    for awk_cmd in "${AWK_BINS[@]}"; do
        run bash -c "printf '%s\n' '$input' | '$awk_cmd' '$AWK_SCRIPT'"
        [ "$status" -eq 0 ]
        [ "$output" = "$expected" ]
    done
}

@test "Fixed program handles number at the end of the line" {
    input="the constant pi is 3.14159"
    expected="the constant pi is 3.14"

    for awk_cmd in "${AWK_BINS[@]}"; do
        run bash -c "printf '%s\n' '$input' | '$awk_cmd' '$AWK_SCRIPT'"
        [ "$status" -eq 0 ]
        [ "$output" = "$expected" ]
    done
}

@test "Fixed program handles numbers at both start and end" {
    input="1.2345 in the beginning and at end 9.8765"
    expected="1.23 in the beginning and at end 9.88"

    for awk_cmd in "${AWK_BINS[@]}"; do
        run bash -c "printf '%s\n' '$input' | '$awk_cmd' '$AWK_SCRIPT'"
        [ "$status" -eq 0 ]
        [ "$output" = "$expected" ]
    done
}

@test "README L941-948 contains corrected regex and no stray leading backslashes" {
    README_FILE="${BATS_TEST_DIRNAME}/../../README.md"
    [ -f "$README_FILE" ]

    # Verify corrected regex
    run grep -F 'match($0, /[0-9]+\.[0-9]+/)' "$README_FILE"
    [ "$status" -eq 0 ]

    # Extract the code block under 'Round all numbers of file'
    code_block="$(awk '/##### Round all numbers of file/{flag=1; next} flag && /^##### /{flag=0} flag' "$README_FILE")"

    # Verify no stray leading backslashes exist in the code block
    echo "$code_block" | grep -v '```' | while read -r line; do
        [[ "$line" =~ ^[[:space:]]*\\ ]] && exit 1 || true
    done
}

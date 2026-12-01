#!/usr/bin/env bash

answers="${1:?Usage: check.sh answers.sh}"
passed=0
failed=0

check() {
    local number="$1"
    local input="$2"
    local expected="$3"
    local actual

    if actual=$(printf '%s\n' "$input" | bash "$answers" "$number") &&
        [ "$actual" = "$expected" ]; then
        echo "PASS: Exercise $number"
        passed=$((passed + 1))
    else
        echo "FAIL: Exercise $number"
        printf 'Expected: <%s>\n' "$expected"
        printf 'Actual:   <%s>\n' "$actual"
        failed=$((failed + 1))
    fi
}

check 1 "A-1-e x A-2-e" " x "
check 2 "A-12-e A-cat-e A-34-e" " A-cat-e "
check 3 "A-1-e and A-2-e" "X and X"
check 4 "Start A-42-e End" "Start  End"
check 5 "Hello Linux" "Hello Linux"
check 6 "A-abc-e A-ab-cd-e" " A-ab-cd-e"

echo "$passed passed, $failed failed"

[ "$failed" -eq 0 ]

#!/usr/bin/env bash
set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)

bindings=$(printf '%s\n' 'set -o emacs' 'bind -P' 'exit' |
    INPUTRC="$dir/test.inputrc" script -q -e -c 'bash --noprofile --norc -i' /dev/null)

grep -F 'upcase-word' <<< "$bindings" | grep -F '"\C-xu"'
echo "PASS: Custom uppercase binding"

grep -F 'upcase-word' <<< "$bindings" | grep -F '"\eu"'
echo "PASS: Default uppercase binding"

grep -F 'downcase-word' <<< "$bindings" | grep -F '"\el"'
echo "PASS: Default lowercase binding"

grep -F 'capitalize-word' <<< "$bindings" | grep -F '"\ec"'
echo "PASS: Default capitalize binding"

echo "All 4 checks passed"

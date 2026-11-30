#!/usr/bin/env bash
# Verifies that `!!:p` only prints the previous command and does not run it.
set -euo pipefail
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
marker="$tmp/side_effect"
# `: touch FILE` is a no-op; `!!:s/: //:p` builds "touch FILE" and must only PRINT it.
out=$(printf 'set -o history\n: touch %s\n!!:s/: //:p\nexit\n' "$marker" \
  | HISTFILE=/dev/null bash --norc -i 2>&1 || true)
echo "$out" | grep -q "^touch $marker" || { echo "FAIL: !!:p did not print the command"; echo "$out"; exit 1; }
[[ ! -e $marker ]] || { echo "FAIL: !!:p executed the command"; exit 1; }
echo "PASS: !!:p printed 'touch $marker' and the file was not created"
# README must carry the safety tip
grep -q 'histverify' "$(dirname "$0")/../../README.md" || { echo "FAIL: README tip missing"; exit 1; }
echo "PASS: README contains the histverify tip"

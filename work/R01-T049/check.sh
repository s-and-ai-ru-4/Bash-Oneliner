#!/usr/bin/env bash
# Usage: bash check.sh path/to/ask_yn.sh
set -u
s=${1:?usage: check.sh ask_yn.sh}; fail=0
t() { # name, input (printf format), expected exit code
  printf "$2" | bash "$s" 2>/dev/null; rc=$?
  if [[ $rc -eq $3 ]]; then echo "PASS: $1 -> $rc"; else echo "FAIL: $1 -> $rc (want $3)"; fail=1; fi
}
t "y"          'y'   0
t "Y"          'Y'   0
t "n"          'n'   1
t "N"          'N'   1
t "Enter"      '\n'  1
t "x then y"   'xy'  0
# timeout: stdin is an open pipe that sends nothing for >5 s
start=$SECONDS; (sleep 7) | bash "$s" 2>/dev/null; rc=$?; took=$((SECONDS-start))
if [[ $rc -eq 1 && $took -ge 5 && $took -le 7 ]]; then echo "PASS: timeout -> $rc after ~${took}s"; else echo "FAIL: timeout rc=$rc took=${took}s"; fail=1; fi
grep -q 'read -t 5 -n1 -rsp' "$(dirname "$0")/../../README.md" && echo "PASS: README updated" || { echo "FAIL: README"; fail=1; }
exit $fail

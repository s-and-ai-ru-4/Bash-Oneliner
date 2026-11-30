#!/usr/bin/env bash
# All four "join lines" methods must give the same bytes, except for trailing-newline handling.
set -euo pipefail
in=$'line1\nline2\nline3\n'
a=$(printf %s "$in" | sed ':a;N;$!ba;s/\n//g' | od -c)
b=$(printf %s "$in" | sed -z 's/\n//g' | od -c)
c=$(printf %s "$in" | tr -d '\n' | od -c)
d=$(printf %s "$in" | paste -sd '' | od -c)
echo "sed loop : $a"; echo "sed -z   : $b"; echo "tr -d    : $c"; echo "paste -sd: $d"
# sed loop and paste re-add one trailing \n; sed -z and tr remove every \n.
[[ $a == "$d" ]] || { echo "FAIL: sed loop != paste"; exit 1; }
[[ $b == "$c" ]] || { echo "FAIL: sed -z != tr"; exit 1; }
[[ $(printf %s "$in" | sed ':a;N;$!ba;s/\n//g') == "$(printf %s "$in" | tr -d '\n')" ]] \
  || { echo "FAIL: content differs"; exit 1; }
echo "PASS: same content; sed loop/paste end with \\n, sed -z/tr do not"
grep -q "sed -z 's/\\\\n//g'" "$(dirname "$0")/../../README.md" || { echo "FAIL: README missing alternatives"; exit 1; }
echo "PASS: README has the alternatives"

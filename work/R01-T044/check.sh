#!/usr/bin/env bash
set -euo pipefail

# Automated check for R01-T044: LC_ALL=C vs UTF-8 sort order and non-ASCII behavior

c_short=$(printf '%s\n' B a _ | LC_ALL=C sort | tr '\n' ' ' | sed 's/ *$//')
utf8_short=$(printf '%s\n' B a _ | LC_ALL=en_US.UTF-8 sort | tr '\n' ' ' | sed 's/ *$//')

if [[ "$c_short" != "B _ a" ]]; then
  echo "FAIL: expected LC_ALL=C sort of 'B a _' to be 'B _ a', got '$c_short'" >&2
  exit 1
fi

if [[ "$utf8_short" != "_ a B" ]]; then
  echo "FAIL: expected LC_ALL=en_US.UTF-8 sort of 'B a _' to be '_ a B', got '$utf8_short'" >&2
  exit 1
fi

if [[ "$c_short" == "$utf8_short" ]]; then
  echo "FAIL: C and en_US.UTF-8 sort orders should differ" >&2
  exit 1
fi

c_words=$(printf '%s\n' apple Banana _x éclair Zebra 10 9 | LC_ALL=C sort | tr '\n' ' ' | sed 's/ *$//')
utf8_words=$(printf '%s\n' apple Banana _x éclair Zebra 10 9 | LC_ALL=en_US.UTF-8 sort | tr '\n' ' ' | sed 's/ *$//')

if [[ "$c_words" != "10 9 Banana Zebra _x apple éclair" ]]; then
  echo "FAIL: unexpected LC_ALL=C sort order: '$c_words'" >&2
  exit 1
fi

if [[ "$utf8_words" != "_x 10 9 apple Banana éclair Zebra" ]]; then
  echo "FAIL: unexpected LC_ALL=en_US.UTF-8 sort order: '$utf8_words'" >&2
  exit 1
fi

c_len=$(LC_ALL=C bash -c 's="éclair"; echo ${#s}')
utf8_len=$(LC_ALL=en_US.UTF-8 bash -c 's="éclair"; echo ${#s}')
if [[ "$c_len" != "7" || "$utf8_len" != "6" ]]; then
  echo "FAIL: expected C length 7 and UTF-8 length 6 for 'éclair', got C=$c_len UTF-8=$utf8_len" >&2
  exit 1
fi

if ! grep -q "LC_ALL=C sort" README.md || ! grep -q "LC_ALL=en_US.UTF-8 sort" README.md; then
  echo "FAIL: README.md is missing the LC_ALL=C vs UTF-8 sort example" >&2
  exit 1
fi

echo "PASS: R01-T044 checks succeeded (C: '$c_short' vs UTF-8: '$utf8_short')"

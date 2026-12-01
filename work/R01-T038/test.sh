#!/usr/bin/env bash
set -euo pipefail

task_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fixture_dir="$task_dir/fixtures"
temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT

for name in normal single_line empty no_trailing_newline; do
  actual="$temp_dir/$name.actual"
  expected="$fixture_dir/$name.expected"

  sed '$d' "$fixture_dir/$name.input" > "$actual"
  if ! cmp -s "$expected" "$actual"; then
    printf 'FAIL: sed $d output differs for %s\n' "$name" >&2
    diff -u "$expected" "$actual" || true
    exit 1
  fi
  printf 'PASS: %s\n' "$name"
done

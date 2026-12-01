#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LC_ALL="${TASK_LOCALE:-C.UTF-8}"

gnu_tr="${GNU_TR:-}"
if [[ -z "$gnu_tr" ]]; then
  if command -v gtr >/dev/null 2>&1; then
    gnu_tr="$(command -v gtr)"
  else
    gnu_tr="$(command -v tr || true)"
  fi
fi
busybox_bin="${BUSYBOX:-busybox}"
gawk_bin="${GAWK:-gawk}"
bash_bin="${BASH_BIN:-bash}"

for tool in "$gnu_tr" "$busybox_bin" "$gawk_bin" "$bash_bin"; do
  if [[ -z "$tool" ]] || ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Missing required tool: %s\n' "${tool:-GNU tr (gtr or GNU tr)}" >&2
    exit 2
  fi
done

if ! "$gnu_tr" --version 2>/dev/null | head -n 1 | grep -q 'GNU coreutils'; then
  printf 'GNU_TR must point to GNU coreutils tr (on macOS install coreutils and set GNU_TR=gtr).\n' >&2
  exit 2
fi

bash_major="$($bash_bin -c 'printf "%s" "${BASH_VERSINFO[0]}"')"
if (( bash_major < 4 )); then
  printf 'BASH_BIN must point to Bash 4 or newer (found %s).\n' "$bash_major" >&2
  exit 2
fi

ascii='hello/world ABC xyz 123'
expected='HELLO/WORLD ABC XYZ 123'
assert_equal() {
  local label="$1" actual="$2"
  if [[ "$actual" != "$expected" ]]; then
    printf '%s output mismatch\nExpected: %s\nActual:   %s\n' "$label" "$expected" "$actual" >&2
    exit 1
  fi
}

gnu_range="$(printf '%s' "$ascii" | "$gnu_tr" /a-z/ /A-Z/)"
busybox_range="$(printf '%s' "$ascii" | "$busybox_bin" tr /a-z/ /A-Z/)"
posix_class="$(printf '%s' "$ascii" | "$gnu_tr" '[:lower:]' '[:upper:]')"
gawk_upper="$(printf '%s\n' "$ascii" | "$gawk_bin" '{ print toupper($0) }')"
bash_upper="$("$bash_bin" -c 'text=$1; printf "%s" "${text^^}"' _ "$ascii")"

assert_equal 'GNU tr ranges' "$gnu_range"
assert_equal 'BusyBox tr ranges' "$busybox_range"
assert_equal 'GNU tr character classes' "$posix_class"
assert_equal 'gawk toupper' "$gawk_upper"
assert_equal 'Bash uppercase expansion' "$bash_upper"

slash_result="$(printf '%s' 'a/b' | "$gnu_tr" /a-z/ /A-Z/)"
if [[ "$slash_result" != 'A/B' ]]; then
  printf 'Slash mapping mismatch: expected A/B, got %s\n' "$slash_result" >&2
  exit 1
fi

sample='straße café ÉCOLE'
printf 'Locale: %s\n' "$LC_ALL"
printf 'GNU tr ranges: %s\n' "$(printf '%s' "$sample" | "$gnu_tr" /a-z/ /A-Z/)"
printf 'BusyBox tr ranges: %s\n' "$(printf '%s' "$sample" | "$busybox_bin" tr /a-z/ /A-Z/)"
printf 'GNU tr classes: %s\n' "$(printf '%s' "$sample" | "$gnu_tr" '[:lower:]' '[:upper:]')"
printf 'gawk toupper: %s\n' "$(printf '%s\n' "$sample" | "$gawk_bin" '{ print toupper($0) }')"
printf 'Bash expansion: %s\n' "$("$bash_bin" -c 'text=$1; printf "%s" "${text^^}"' _ "$sample")"
printf 'ASCII checks: all five methods returned %s\n' "$expected"
printf 'Slash check: a/b -> %s\n' "$slash_result"

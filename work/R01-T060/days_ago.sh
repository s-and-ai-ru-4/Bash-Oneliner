#!/usr/bin/env sh
set -eu

if [ "$#" -ne 1 ]; then
  printf 'Usage: %s <non-negative-integer>\n' "$0" >&2
  exit 1
fi

days=$1
case "$days" in
  '' | *[!0-9]*)
    printf 'Error: "%s" is not a non-negative integer\n' "$days" >&2
    exit 1
    ;;
esac

if date --version >/dev/null 2>&1; then
  date -d "${days} days ago" +%F
elif date -v-0d >/dev/null 2>&1; then
  date -v-"${days}"d +%F
else
  printf 'Error: unsupported date implementation (requires GNU or BSD date)\n' >&2
  exit 1
fi

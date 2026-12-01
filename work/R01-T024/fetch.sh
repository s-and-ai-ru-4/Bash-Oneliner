#!/usr/bin/env bash

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 URL OUT" >&2
    exit 1
fi

url="$1"
out="$2"

tmp=$(mktemp -- "${out}.tmp.XXXXXX") || exit 1
trap 'rm -f -- "$tmp"' EXIT

if wget -O "$tmp" -- "$url"; then
    mv -T -- "$tmp" "$out"
else
    exit $?
fi

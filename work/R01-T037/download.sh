#!/usr/bin/env bash
set -euo pipefail

data="${1:-file.txt}"
url="${2:-https://raw.githubusercontent.com/onceupon/Bash-Oneliner/master/LICENSE}"
tmp="${data}.part.$$"
etag_file="${data}.etag"
etag_tmp="${etag_file}.part.$$"
trap 'rm -f "$tmp" "$etag_tmp"' EXIT

curl_args=(-fsSL --retry 2 --connect-timeout 10 --max-time 45 \
  -o "$tmp" -w '%{http_code}' --etag-save "$etag_tmp")
if [[ "${CURL_VERBOSE:-0}" == 1 ]]; then
  curl_args+=(-v)
fi
if [[ -s "$data" && -s "$etag_file" ]]; then
  curl_args+=(--etag-compare "$etag_file")
elif [[ -s "$data" ]]; then
  curl_args+=(-z "$data")
fi

status="$(curl "${curl_args[@]}" "$url")"
case "$status" in
  304)
    rm -f "$tmp"
    if [[ -s "$etag_tmp" ]]; then
      mv -f "$etag_tmp" "$etag_file"
    fi
    printf 'Not modified (HTTP 304): %s\n' "$data"
    ;;
  2*)
    mv -f "$tmp" "$data"
    if [[ -s "$etag_tmp" ]]; then
      mv -f "$etag_tmp" "$etag_file"
    else
      rm -f "$etag_file"
    fi
    printf 'Downloaded (HTTP %s): %s\n' "$status" "$data"
    ;;
  *)
    printf 'Unexpected HTTP status %s for %s\n' "$status" "$url" >&2
    exit 1
    ;;
esac

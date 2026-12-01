#!/usr/bin/env bash
set -euo pipefail

task_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
report="$task_dir/live-results.txt"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

{
  printf 'Platform: %s\n' "$(. /etc/os-release && printf '%s' "$PRETTY_NAME")"

  printf '\nOriginal example.net snippet:\n'
  (
    cd "$work_dir"
    data=file.txt
    url="http://www.example.net/$data"
    if [ ! -s $data ];then
      wget $url
    fi
  ) >"$work_dir/original.log" 2>&1 || original_status=$?
  original_status="${original_status:-0}"
  cat "$work_dir/original.log"
  printf 'Original snippet exit status: %s\n' "$original_status"

  data="$work_dir/LICENSE"
  url=https://raw.githubusercontent.com/onceupon/Bash-Oneliner/master/LICENSE
  printf '\nFirst conditional download:\n'
  bash "$task_dir/download.sh" "$data" "$url"
  first_hash="$(sha256sum "$data" | cut -d' ' -f1)"
  printf 'SHA-256: %s\n' "$first_hash"

  printf '\nVerbose curl -z request (If-Modified-Since):\n'
  mtime_file="$work_dir/mtime-check.part"
  mtime_status="$(curl -v -fsSL --retry 2 --connect-timeout 10 --max-time 30 \
    -z "$data" -o "$mtime_file" -w '%{http_code}' "$url" \
    2>"$work_dir/curl-z-verbose.log")" || mtime_status=error
  printf 'HTTP status from -z: %s\n' "$mtime_status"
  cat "$work_dir/curl-z-verbose.log"

  printf '\nSecond helper run with verbose ETag headers:\n'
  CURL_VERBOSE=1 bash "$task_dir/download.sh" "$data" "$url" \
    2>"$work_dir/curl-etag-verbose.log"
  cat "$work_dir/curl-etag-verbose.log"
  final_hash="$(sha256sum "$data" | cut -d' ' -f1)"
  printf 'SHA-256 after conditional requests: %s\n' "$final_hash"
  [ "$first_hash" = "$final_hash" ]
} 2>&1 | tee "$report"

printf '\nSaved live evidence to %s\n' "$report"

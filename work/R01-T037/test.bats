#!/usr/bin/env bats

setup() {
  task_dir="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  temp_dir="$(mktemp -d)"
  data="$temp_dir/download.txt"
  port_file="$temp_dir/port"
  python3 "$task_dir/test_server.py" "$port_file" >"$temp_dir/server.log" 2>&1 &
  server_pid=$!

  for _ in {1..50}; do
    [ -s "$port_file" ] && break
    sleep 0.1
  done
  [ -s "$port_file" ]
  url="http://127.0.0.1:$(cat "$port_file")/LICENSE"
}

teardown() {
  kill "$server_pid" 2>/dev/null || true
  wait "$server_pid" 2>/dev/null || true
  rm -rf "$temp_dir"
}

@test "downloads a missing file and verifies its SHA-256" {
  run bash "$task_dir/download.sh" "$data" "$url"
  [ "$status" -eq 0 ]
  [ "$output" = "Downloaded (HTTP 200): $data" ]
  [ "$(cat "$data")" = 'Task 4 fixture: verified download' ]

  expected="$(printf '%s\n' 'Task 4 fixture: verified download' | sha256sum | cut -d' ' -f1)"
  actual="$(sha256sum "$data" | cut -d' ' -f1)"
  [ "$actual" = "$expected" ]
}

@test "uses the saved ETag and preserves the unchanged file on HTTP 304" {
  run bash "$task_dir/download.sh" "$data" "$url"
  [ "$status" -eq 0 ]
  before_hash="$(sha256sum "$data" | cut -d' ' -f1)"
  before_mtime="$(python3 -c 'import os,sys; print(os.stat(sys.argv[1]).st_mtime_ns)' "$data")"
  [ -s "$data.etag" ]

  run bash "$task_dir/download.sh" "$data" "$url"
  [ "$status" -eq 0 ]
  [ "$output" = "Not modified (HTTP 304): $data" ]
  [ "$(sha256sum "$data" | cut -d' ' -f1)" = "$before_hash" ]
  [ "$(python3 -c 'import os,sys; print(os.stat(sys.argv[1]).st_mtime_ns)' "$data")" = "$before_mtime" ]
  [ -z "$(find "$temp_dir" -maxdepth 1 -name 'download.txt.part.*' -print -quit)" ]
}

@test "curl -z uses If-Modified-Since when a server provides Last-Modified" {
  run bash "$task_dir/download.sh" "$data" "$url"
  [ "$status" -eq 0 ]
  before_hash="$(sha256sum "$data" | cut -d' ' -f1)"
  response="$temp_dir/recheck"

  run curl -fsSL -z "$data" -o "$response" -w '%{http_code}' "$url"
  [ "$status" -eq 0 ]
  [ "$output" = "304" ]
  [ ! -s "$response" ]
  [ "$(sha256sum "$data" | cut -d' ' -f1)" = "$before_hash" ]
}

@test "a bad URL fails without leaving a partial destination" {
  printf 'known good contents\n' > "$data"
  before_hash="$(sha256sum "$data" | cut -d' ' -f1)"
  run bash "$task_dir/download.sh" "$data" "${url}/missing"
  [ "$status" -ne 0 ]
  [ "$(sha256sum "$data" | cut -d' ' -f1)" = "$before_hash" ]
  [ -z "$(find "$temp_dir" -maxdepth 1 -name 'download.txt.part.*' -print -quit)" ]
}

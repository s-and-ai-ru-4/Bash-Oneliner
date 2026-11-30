#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
  OUT_FILE="$(mktemp)"
  ERR_FILE="$(mktemp)"
}

teardown() {
  rm -f "$OUT_FILE" "$ERR_FILE"
}

is_bsd_xargs_on_macos() {
  [ "$(uname -s)" = "Darwin" ] && ! xargs --version >/dev/null 2>&1
}

@test "echo x | xargs -t abcd fails treating abcd as a command" {
  local rc=0
  bash -c 'echo x | xargs -t abcd' >"$OUT_FILE" 2>"$ERR_FILE" || rc=$?

  local out err
  out="$(cat "$OUT_FILE")"
  err="$(cat "$ERR_FILE")"

  [ "$rc" -eq 127 ]
  [ -z "$out" ]
  [[ "$err" == *"abcd x"* ]]
  [[ "$err" == *"abcd: No such file or directory"* ]]
}

@test "xargs -t abcd </dev/null errors on GNU/BusyBox xargs (or skips on BSD)" {
  local rc=0
  bash -c 'xargs -t abcd </dev/null' >"$OUT_FILE" 2>"$ERR_FILE" || rc=$?

  local out err
  out="$(cat "$OUT_FILE")"
  err="$(cat "$ERR_FILE")"

  [ -z "$out" ]
  if is_bsd_xargs_on_macos; then
    [ "$rc" -eq 0 ]
    [ -z "$err" ]
  else
    [ "$rc" -eq 127 ]
    [[ "$err" == *"abcd: No such file or directory"* ]]
  fi
}

@test "echo abcd | xargs -t writes 'echo abcd' to stderr and 'abcd' to stdout (checked separately)" {
  local rc=0
  bash -c 'echo abcd | xargs -t' >"$OUT_FILE" 2>"$ERR_FILE" || rc=$?

  local out err
  out="$(cat "$OUT_FILE")"
  err="$(cat "$ERR_FILE")"

  [ "$rc" -eq 0 ]
  [ "$out" = "abcd" ]
  if is_bsd_xargs_on_macos; then
    [ "$err" = "/bin/echo abcd" ]
  else
    [ "$err" = "echo abcd" ]
  fi
}

@test "README.md L1014-1020 shows corrected echo abcd | xargs -t entry without bin/echo" {
  local section
  section="$(sed -n '1014,1020p' "$REPO_ROOT/README.md")"

  [[ "$section" == *"##### Print command along with output"* ]]
  [[ "$section" == *"echo abcd | xargs -t"* ]]
  [[ "$section" == *"# echo abcd"* ]]
  [[ "$section" == *"# abcd"* ]]
  [[ "$section" != *"xargs -t abcd"* ]]
  [[ "$section" != *"bin/echo"* ]]
}

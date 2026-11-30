#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DAYS_AGO="$SCRIPT_DIR/days_ago.sh"

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

PYTHON_BIN=""
if command -v python3 >/dev/null 2>&1; then
  PYTHON_BIN="python3"
elif command -v python >/dev/null 2>&1; then
  PYTHON_BIN="python"
else
  echo "FAIL: python3/python is required for comparison tests" >&2
  exit 1
fi

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

echo "=== Host environment ==="
uname -a
bash --version | head -n 1
if date --version >/dev/null 2>&1; then
  echo "Detected date implementation: GNU ($(date --version | head -n 1))"
elif date -v-0d >/dev/null 2>&1; then
  echo "Detected date implementation: BSD/macOS"
else
  fail "unsupported host date implementation"
fi
"$PYTHON_BIN" --version

echo "=== Valid inputs (0, 1, 7) and Python calendar comparison ==="
for n in 0 1 7; do
  actual="$(bash "$DAYS_AGO" "$n")"
  if [[ ! "$actual" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    fail "days_ago.sh $n did not output %F format: '$actual'"
  fi

  expected="$("$PYTHON_BIN" -c '
import datetime, sys
n = int(sys.argv[1])
print((datetime.date.today() - datetime.timedelta(days=n)).strftime("%Y-%m-%d"))
' "$n")"

  if [ "$actual" != "$expected" ]; then
    fail "mismatch for N=$n: days_ago.sh='$actual' vs python='$expected'"
  fi
  echo "PASS: N=$n -> $actual (matches Python $expected)"
done

echo "=== Invalid, missing, and negative argument handling ==="
assert_invalid() {
  local desc="$1"
  shift
  local err_file="$TMP_DIR/err.txt"
  if bash "$DAYS_AGO" "$@" >/dev/null 2>"$err_file"; then
    fail "expected non-zero exit for $desc"
  fi
  if [ ! -s "$err_file" ]; then
    fail "expected error message on stderr for $desc"
  fi
  echo "PASS: rejected $desc ($(tr '\n' ' ' < "$err_file" | sed 's/ *$//'))"
}

assert_invalid "missing argument"
assert_invalid "extra argument" 1 2
assert_invalid "negative integer (-1)" -1
assert_invalid "non-numeric string (abc)" abc
assert_invalid "empty string" ""
assert_invalid "decimal number (1.5)" 1.5

echo "=== GNU vs BSD detection unit tests (isolated PATH stubs) ==="
GNU_BIN="$TMP_DIR/gnu_bin"
BSD_BIN="$TMP_DIR/bsd_bin"
BAD_BIN="$TMP_DIR/bad_bin"
mkdir -p "$GNU_BIN" "$BSD_BIN" "$BAD_BIN"

cat > "$GNU_BIN/date" <<'EOF'
#!/usr/bin/env sh
if [ "${1:-}" = "--version" ]; then
  echo "date (GNU coreutils) mock"
  exit 0
fi
if [ "${1:-}" = "-d" ]; then
  printf 'GNU:%s:%s\n' "$2" "${3:-}"
  exit 0
fi
exit 1
EOF

cat > "$BSD_BIN/date" <<'EOF'
#!/usr/bin/env sh
if [ "${1:-}" = "--version" ]; then
  echo "date: illegal option -- -" >&2
  exit 1
fi
if [ "${1:-}" = "-v-0d" ]; then
  exit 0
fi
case "${1:-}" in
  -v-*d)
    printf 'BSD:%s:%s\n' "$1" "${2:-}"
    exit 0
    ;;
esac
exit 1
EOF

cat > "$BAD_BIN/date" <<'EOF'
#!/usr/bin/env sh
exit 1
EOF

chmod +x "$GNU_BIN/date" "$BSD_BIN/date" "$BAD_BIN/date"

gnu_mock_out="$(PATH="$GNU_BIN:$PATH" bash "$DAYS_AGO" 3)"
if [ "$gnu_mock_out" != "GNU:3 days ago:+%F" ]; then
  fail "GNU detection failed with mock date: '$gnu_mock_out'"
fi
echo "PASS: GNU branch selected when date --version succeeds ($gnu_mock_out)"

bsd_mock_out="$(PATH="$BSD_BIN:$PATH" bash "$DAYS_AGO" 3)"
if [ "$bsd_mock_out" != "BSD:-v-3d:+%F" ]; then
  fail "BSD detection failed with mock date: '$bsd_mock_out'"
fi
echo "PASS: BSD branch selected when date --version fails and -v-0d succeeds ($bsd_mock_out)"

if PATH="$BAD_BIN:$PATH" bash "$DAYS_AGO" 3 >/dev/null 2>"$TMP_DIR/bad_err.txt"; then
  fail "expected failure for unsupported date implementation"
fi
if [ ! -s "$TMP_DIR/bad_err.txt" ]; then
  fail "expected stderr message for unsupported date implementation"
fi
echo "PASS: unsupported date implementation rejected cleanly"

echo "All R01-T060 tests passed."

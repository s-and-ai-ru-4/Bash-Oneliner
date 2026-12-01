#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXTURE="${SCRIPT_DIR}/fixture.txt"
TMPDIR_WORK="$(mktemp -d)"
trap 'rm -rf "${TMPDIR_WORK}"' EXIT

# Locate GNU sed
if command -v gsed >/dev/null 2>&1; then
  GNU_SED="gsed"
elif sed --version >/dev/null 2>&1; then
  GNU_SED="sed"
else
  echo "ERROR: GNU sed is required (install gnu-sed on macOS or run on Linux)" >&2
  exit 1
fi

# Locate BusyBox
if ! command -v busybox >/dev/null 2>&1; then
  echo "ERROR: busybox is required" >&2
  exit 1
fi

echo "=== Versions ==="
"${GNU_SED}" --version | head -n 1
busybox sed --help 2>&1 | head -n 1 || busybox | head -n 1

echo "=== Fixture (cat -A) ==="
cat -A "${FIXTURE}" 2>/dev/null || cat -ev "${FIXTURE}"

echo "=== Testing forms ==="
for label in "gnu_slash_s" "gnu_caret_dollar" "gnu_posix" "busybox_slash_s" "busybox_caret_dollar" "busybox_posix"; do
  out="${TMPDIR_WORK}/${label}.out"
  case "${label}" in
    gnu_slash_s)
      "${GNU_SED}" '/^\s*$/d' "${FIXTURE}" > "${out}"
      ;;
    gnu_caret_dollar)
      "${GNU_SED}" '/^$/d' "${FIXTURE}" > "${out}"
      ;;
    gnu_posix)
      "${GNU_SED}" '/^[[:space:]]*$/d' "${FIXTURE}" > "${out}"
      ;;
    busybox_slash_s)
      busybox sed '/^\s*$/d' "${FIXTURE}" > "${out}"
      ;;
    busybox_caret_dollar)
      busybox sed '/^$/d' "${FIXTURE}" > "${out}"
      ;;
    busybox_posix)
      busybox sed '/^[[:space:]]*$/d' "${FIXTURE}" > "${out}"
      ;;
  esac
  echo "--- ${label} (lines=$(wc -l < "${out}")) ---"
  cat -A "${out}" 2>/dev/null || cat -ev "${out}"
done

# Assert POSIX form gives identical output in GNU sed and BusyBox sed
if ! cmp -s "${TMPDIR_WORK}/gnu_posix.out" "${TMPDIR_WORK}/busybox_posix.out"; then
  echo "FAIL: POSIX form output differs between GNU sed and BusyBox sed!" >&2
  diff -u "${TMPDIR_WORK}/gnu_posix.out" "${TMPDIR_WORK}/busybox_posix.out" >&2 || true
  exit 1
fi
echo "PASS: POSIX sed '/^[[:space:]]*\$/d' gives identical output in GNU sed and BusyBox sed."

# Assert POSIX form removed empty, space/tab, and CRLF blank lines, leaving 3 non-blank lines
EXPECTED="${TMPDIR_WORK}/expected.out"
printf 'alpha\nbeta\ngamma\r\n' > "${EXPECTED}"
if ! cmp -s "${TMPDIR_WORK}/gnu_posix.out" "${EXPECTED}"; then
  echo "FAIL: POSIX form output did not match expected non-blank lines!" >&2
  exit 1
fi
echo "PASS: POSIX form removed empty, space/tab-only, and CRLF blank lines."

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXTURES="${SCRIPT_DIR}/fixtures"
TMPDIR_WORK="$(mktemp -d)"
trap 'rm -rf "${TMPDIR_WORK}"' EXIT

PASS=0
FAIL=0

check_case() {
  local name="$1"
  local tool="$2"
  local input_file="$3"
  local expected_file="$4"
  local actual_file="${TMPDIR_WORK}/${name}.${tool}.out"

  if [ "${tool}" = "sed" ]; then
    sed -e 's/^/bbo/' "${input_file}" > "${actual_file}"
  elif [ "${tool}" = "awk" ]; then
    awk '{print "bbo" $0}' "${input_file}" > "${actual_file}"
  else
    echo "Unknown tool: ${tool}" >&2
    return 1
  fi

  if cmp -s "${actual_file}" "${expected_file}"; then
    echo "PASS: ${name} (${tool})"
    PASS=$((PASS + 1))
  else
    echo "FAIL: ${name} (${tool}) output did not match ${expected_file}" >&2
    od -c "${actual_file}" >&2
    od -c "${expected_file}" >&2
    FAIL=$((FAIL + 1))
  fi
}

check_case "normal" "sed" "${FIXTURES}/normal.txt" "${FIXTURES}/normal.expected"
check_case "normal" "awk" "${FIXTURES}/normal.txt" "${FIXTURES}/normal.expected"

check_case "empty_lines" "sed" "${FIXTURES}/empty_lines.txt" "${FIXTURES}/empty_lines.expected"
check_case "empty_lines" "awk" "${FIXTURES}/empty_lines.txt" "${FIXTURES}/empty_lines.expected"

check_case "crlf" "sed" "${FIXTURES}/crlf.txt" "${FIXTURES}/crlf.expected"
check_case "crlf" "awk" "${FIXTURES}/crlf.txt" "${FIXTURES}/crlf.expected"

check_case "no_trailing_newline" "sed" "${FIXTURES}/no_trailing_newline.txt" "${FIXTURES}/no_trailing_newline.sed.expected"
check_case "no_trailing_newline" "awk" "${FIXTURES}/no_trailing_newline.txt" "${FIXTURES}/no_trailing_newline.awk.expected"

echo "--- CRLF visible control characters ---"
if cat -A "${FIXTURES}/crlf.expected" >/dev/null 2>&1; then
  echo "cat -A (sed output):"
  sed -e 's/^/bbo/' "${FIXTURES}/crlf.txt" | cat -A
  echo "cat -A (awk output):"
  awk '{print "bbo" $0}' "${FIXTURES}/crlf.txt" | cat -A
else
  echo "cat -ev (sed output):"
  sed -e 's/^/bbo/' "${FIXTURES}/crlf.txt" | cat -ev
  echo "cat -ev (awk output):"
  awk '{print "bbo" $0}' "${FIXTURES}/crlf.txt" | cat -ev
fi

echo "Summary: ${PASS} passed, ${FAIL} failed"
if [ "${FAIL}" -ne 0 ]; then
  exit 1
fi

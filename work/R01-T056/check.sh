#!/usr/bin/env bash
set -euo pipefail

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Test $_ inside a non-interactive Bash script.
cat > "$tmp/test_last_arg.sh" <<'SCRIPT'
#!/usr/bin/env bash
printf '%s\n' "$0" >/dev/null
printf '%s\n' "$_"
SCRIPT

result="$(bash "$tmp/test_last_arg.sh")"

if [[ "$result" != "$tmp/test_last_arg.sh" ]]; then
    echo "FAIL: \$_ did not expand as expected."
    echo "Got: $result"
    exit 1
fi

echo "PASS: \$_ works in a non-interactive Bash script."

# Test !$ using an interactive Bash session.
result="$(
    printf 'ls /etc/hosts\nhead !$\nexit\n' |
    HISTFILE=/dev/null bash --noprofile --norc -i 2>/dev/null
)"

if ! grep -q '/etc/hosts' <<< "$result" ||
   ! grep -q '127.0.0.1' <<< "$result"; then
    echo "FAIL: !\$ did not expand as expected."
    echo "$result"
    exit 1
fi

echo "PASS: !\$ expands in an interactive Bash session."
echo "All checks passed."

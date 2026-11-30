#!/usr/bin/env bash
set -euo pipefail

# normalise.sh - Normalize user listings from 'users', 'who', and 'loginctl' into a sorted unique list.
# Usage:
#   normalise.sh users [file]      Normalize space-separated 'users' output
#   normalise.sh who [file]        Normalize 'who' output
#   normalise.sh loginctl [file]   Normalize 'loginctl list-users' output
#   normalise.sh test              Run normalization self-tests comparing all three formats

mode="${1:-test}"
input_file="${2:-}"

normalise_users() {
    if [ -n "$input_file" ] && [ -f "$input_file" ]; then
        tr ' ' '\n' < "$input_file" | grep -v '^$' | sort -u
    elif [ ! -t 0 ]; then
        tr ' ' '\n' | grep -v '^$' | sort -u
    else
        users 2>/dev/null | tr ' ' '\n' | grep -v '^$' | sort -u
    fi
}

normalise_who() {
    if [ -n "$input_file" ] && [ -f "$input_file" ]; then
        awk '{print $1}' "$input_file" | grep -v '^$' | sort -u
    elif [ ! -t 0 ]; then
        awk '{print $1}' | grep -v '^$' | sort -u
    else
        who 2>/dev/null | awk '{print $1}' | grep -v '^$' | sort -u
    fi
}

normalise_loginctl() {
    if [ -n "$input_file" ] && [ -f "$input_file" ]; then
        awk 'NR>1 && NF>=2 && !/users listed/ {print $2}' "$input_file" | grep -v '^$' | sort -u
    elif [ ! -t 0 ]; then
        awk 'NR>1 && NF>=2 && !/users listed/ {print $2}' | grep -v '^$' | sort -u
    elif command -v loginctl >/dev/null 2>&1; then
        loginctl list-users --no-legend 2>/dev/null | awk '{print $2}' | grep -v '^$' | sort -u
    else
        # If loginctl not available on host (e.g. macOS / non-systemd), return empty or notice
        echo "loginctl unavailable on this platform" >&2
        return 0
    fi
}

case "$mode" in
    users)
        normalise_users
        ;;
    who)
        normalise_who
        ;;
    loginctl)
        normalise_loginctl
        ;;
    test)
        # Self-test: compare all 3 formats on identical session data
        tmp_dir="$(mktemp -d)"
        trap 'rm -rf "$tmp_dir"' EXIT

        # Sample data with multiple sessions (3 sessions for user1, 1 for user2)
        cat << 'EOF' > "$tmp_dir/users.raw"
vishnukumawat vishnukumawat vishnukumawat alice
EOF

        cat << 'EOF' > "$tmp_dir/who.raw"
vishnukumawat ttys000  Nov 30 10:00
vishnukumawat ttys001  Nov 30 10:05
vishnukumawat ttys002  Nov 30 10:10
alice         ttys003  Nov 30 10:15
EOF

        cat << 'EOF' > "$tmp_dir/loginctl.raw"
    UID USER
    501 vishnukumawat
    502 alice

2 users listed.
EOF

        res_users="$(tr ' ' '\n' < "$tmp_dir/users.raw" | grep -v '^$' | sort -u)"
        res_who="$(awk '{print $1}' "$tmp_dir/who.raw" | grep -v '^$' | sort -u)"
        res_loginctl="$(awk 'NR>1 && NF>=2 && !/users listed/ {print $2}' "$tmp_dir/loginctl.raw" | grep -v '^$' | sort -u)"

        if [ "$res_users" = "$res_who" ] && [ "$res_who" = "$res_loginctl" ]; then
            echo "PASS: All three normalized outputs match exactly:"
            printf "%s\n" "$res_users"
            exit 0
        else
            echo "FAIL: Outputs differ"
            echo "users: $res_users"
            echo "who: $res_who"
            echo "loginctl: $res_loginctl"
            exit 1
        fi
        ;;
    *)
        echo "Usage: $0 {users|who|loginctl|test} [file]" >&2
        exit 1
        ;;
esac

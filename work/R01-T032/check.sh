#!/usr/bin/env bash
set -euo pipefail

# Prioritize Homebrew GNU sed and bats on macOS if present
if [ -d "/opt/homebrew/opt/gnu-sed/libexec/gnubin" ]; then
    export PATH="/opt/homebrew/opt/gnu-sed/libexec/gnubin:/opt/homebrew/bin:$PATH"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_FILE="$SCRIPT_DIR/test.bats"

echo "=== Running R01-T032 Automated Checks ==="
echo "Platform: $(uname -s) $(uname -m)"
echo "Bash version: $BASH_VERSION"

# Check if bats is available
if command -v bats >/dev/null 2>&1; then
    echo "Running Bats tests via $(command -v bats)..."
    bats "$TEST_FILE"
    echo "✅ All Bats tests passed!"
else
    echo "Bats not found in PATH. Running fallback inline checks..."
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT

    SED_BIN="sed"
    if command -v gsed >/dev/null 2>&1; then
        SED_BIN="gsed"
    fi

    # Check 1: Backup & deletion
    cd "$TMP_DIR"
    printf "apple\nbbo 1\nbanana\nbbo 2\ncherry\n" > f
    cp f f.orig
    "$SED_BIN" -i.bak '/bbo/d' f
    cmp f.orig f.bak
    ! grep -q 'bbo' f
    grep -q 'banana' f
    echo "PASS: sed -i.bak leaves f.bak identical to original and f without bbo"

    # Check 2: Symlink replacement
    echo "target content" > target
    ln -s target link
    "$SED_BIN" -i 's/target/modified/' link
    [ ! -L link ] && [ -f link ]
    grep -q "target content" target
    grep -q "modified content" link
    echo "PASS: plain sed -i replaces symlink with regular file"

    # Check 3: Symlink preservation
    echo "target2 content" > target2
    ln -s target2 link2
    "$SED_BIN" -i --follow-symlinks 's/target2/modified2/' link2
    [ -L link2 ]
    grep -q "modified2 content" target2
    echo "PASS: sed -i --follow-symlinks preserves symlink and edits target"

    # Check 4: Inode change
    echo "inode test" > f_inode
    if stat -c "%i" f_inode >/dev/null 2>&1; then
        ib="$(stat -c '%i' f_inode)"
    else
        ib="$(stat -f '%i' f_inode)"
    fi
    "$SED_BIN" -i 's/test/modified/' f_inode
    if stat -c "%i" f_inode >/dev/null 2>&1; then
        ia="$(stat -c '%i' f_inode)"
    else
        ia="$(stat -f '%i' f_inode)"
    fi
    [ "$ib" -ne "$ia" ]
    echo "PASS: sed -i changes file inode ($ib -> $ia)"

    # Check 5: README update
    grep -F 'sed -i.bak "/bbo/d" filename' "$SCRIPT_DIR/../../README.md"
    grep -F "sed -i ''" "$SCRIPT_DIR/../../README.md"
    echo "PASS: README.md updated with -i.bak and macOS note"

    echo "✅ All fallback checks passed!"
fi

#!/usr/bin/env bats

setup() {
    # If on macOS with Homebrew GNU sed installed, prioritize gnubin path
    if [ -d "/opt/homebrew/opt/gnu-sed/libexec/gnubin" ]; then
        export PATH="/opt/homebrew/opt/gnu-sed/libexec/gnubin:/opt/homebrew/bin:$PATH"
    fi

    # Determine GNU sed binary
    if sed --version 2>&1 | grep -q "GNU sed"; then
        SED="sed"
    elif command -v gsed >/dev/null 2>&1; then
        SED="gsed"
    else
        SED="sed"
    fi

    # Use unique isolated temp directory for each test
    TEST_DIR="$(mktemp -d)"
    cd "$TEST_DIR"
}

teardown() {
    cd "$BATS_SUITE_DIR" 2>/dev/null || cd /
    rm -rf "$TEST_DIR"
}

@test "sed -i.bak leaves f.bak identical to original (cmp) and f without bbo lines" {
    cat << 'EOF' > f
apple
bbo line 1
banana
bbo line 2
cherry
EOF
    cp f f.orig

    run "$SED" -i.bak '/bbo/d' f
    [ "$status" -eq 0 ]

    # Verify backup exists and is byte-for-byte identical to original
    [ -f f.bak ]
    run cmp f.orig f.bak
    [ "$status" -eq 0 ]

    # Verify bbo lines removed from f
    run grep 'bbo' f
    [ "$status" -eq 1 ]

    # Verify other lines preserved
    run grep 'apple' f
    [ "$status" -eq 0 ]
    run grep 'banana' f
    [ "$status" -eq 0 ]
    run grep 'cherry' f
    [ "$status" -eq 0 ]
}

@test "plain sed -i replaces a symlink with a regular file (breaks the link)" {
    echo "original target content" > target_file
    ln -s target_file symlink_file

    # Verify symlink exists
    [ -L symlink_file ]

    # Run sed -i on symlink without --follow-symlinks
    run "$SED" -i 's/original/modified/' symlink_file
    [ "$status" -eq 0 ]

    # The symlink should now be replaced by a regular file
    [ ! -L symlink_file ]
    [ -f symlink_file ]

    # Target file should remain unchanged
    run grep "original target content" target_file
    [ "$status" -eq 0 ]

    # The former symlink now contains modified content
    run grep "modified target content" symlink_file
    [ "$status" -eq 0 ]
}

@test "sed -i --follow-symlinks edits target file in place and preserves symlink" {
    echo "original target content" > target_file
    ln -s target_file symlink_file

    [ -L symlink_file ]

    run "$SED" -i --follow-symlinks 's/original/modified/' symlink_file
    [ "$status" -eq 0 ]

    # The symlink should still be a symbolic link
    [ -L symlink_file ]

    # The target file should have been modified
    run grep "modified target content" target_file
    [ "$status" -eq 0 ]
}

@test "sed -i changes the inode number of the edited file" {
    echo "initial line" > f

    if stat -c "%i" f >/dev/null 2>&1; then
        inode_before="$(stat -c '%i' f)"
    else
        inode_before="$(stat -f '%i' f)"
    fi

    run "$SED" -i 's/initial/updated/' f
    [ "$status" -eq 0 ]

    if stat -c "%i" f >/dev/null 2>&1; then
        inode_after="$(stat -c '%i' f)"
    else
        inode_after="$(stat -f '%i' f)"
    fi

    [ -n "$inode_before" ]
    [ -n "$inode_after" ]
    [ "$inode_before" -ne "$inode_after" ]
}

@test "macOS / BSD sed requires empty string -i '' for in-place edit without backup" {
    if [ -x "/usr/bin/sed" ] && /usr/bin/sed --version 2>&1 | grep -q "illegal option"; then
        echo "test content" > f_bsd
        run /usr/bin/sed -i '' 's/test/bsd_passed/' f_bsd
        [ "$status" -eq 0 ]
        run grep "bsd_passed" f_bsd
        [ "$status" -eq 0 ]
    else
        skip "Not running on a BSD sed host"
    fi
}

@test "README L643 entry contains sed -i.bak and macOS sed note" {
    README_FILE="${BATS_TEST_DIRNAME}/../../README.md"
    [ -f "$README_FILE" ]

    run grep -F 'sed -i.bak "/bbo/d" filename' "$README_FILE"
    [ "$status" -eq 0 ]

    run grep -i 'macOS' "$README_FILE"
    [ "$status" -eq 0 ]

    run grep -F "sed -i ''" "$README_FILE"
    [ "$status" -eq 0 ]
}

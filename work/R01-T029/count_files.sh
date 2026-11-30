#!/usr/bin/env bash
set -euo pipefail

# Usage: count_files.sh [directory]
# Counts the number of regular files in the directory (non-recursive)
target_dir="${1:-.}"

if [ ! -d "$target_dir" ]; then
    echo "Error: Directory '$target_dir' not found" >&2
    exit 1
fi

# Count regular files using find -maxdepth 1 -type f
# Handled safely via line counting with trimmed whitespace
find "$target_dir" -maxdepth 1 -type f | wc -l | tr -d ' '

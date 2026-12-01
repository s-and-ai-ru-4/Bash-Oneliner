#!/usr/bin/env bash
set -euo pipefail

TMPDIR_WORK="$(mktemp -d)"
TREE="${TMPDIR_WORK}/tree"
OUT="${TMPDIR_WORK}/out"
mkdir -p "${TREE}" "${OUT}"

cleanup() {
  if [ -d "${TREE}/unreadable_dir" ]; then
    chmod 700 "${TREE}/unreadable_dir" 2>/dev/null || true
  fi
  rm -rf "${TMPDIR_WORK}"
}
trap cleanup EXIT

# 1. Build fixture tree: 50,000 regular files + hidden files + symlinks + unreadable folder
python3 - "${TREE}" <<'PY'
import os, sys

root = sys.argv[1]
# 50 subdirectories x 1,000 files = 50,000 regular files
for d in range(50):
    dpath = os.path.join(root, f"dir_{d:02d}")
    os.makedirs(dpath, exist_ok=True)
    for f in range(1000):
        open(os.path.join(dpath, f"file_{f:04d}.txt"), "wb").close()

# Hidden file and hidden directory
open(os.path.join(root, ".hidden_root.txt"), "wb").close()
os.makedirs(os.path.join(root, ".hidden_dir"), exist_ok=True)
open(os.path.join(root, ".hidden_dir", "inside_hidden.txt"), "wb").close()

# Symlink to a regular file and symlink to a directory
os.symlink(os.path.join(root, "dir_00", "file_0000.txt"), os.path.join(root, "symlink_to_file.txt"))
os.symlink(os.path.join(root, "dir_00"), os.path.join(root, "symlink_to_dir"))

# Unreadable folder containing a file
unreadable = os.path.join(root, "unreadable_dir")
os.makedirs(unreadable, exist_ok=True)
open(os.path.join(unreadable, "secret.txt"), "wb").close()
os.chmod(unreadable, 0o000)
PY

echo "=== Fixture Summary ==="
echo "Created 50,000 regular files + 2 hidden files + 2 symlinks + 1 chmod-000 dir in ${TREE}"

# Locate fd/fdfind
FD_BIN=""
if command -v fdfind >/dev/null 2>&1; then
  FD_BIN="fdfind"
elif command -v fd >/dev/null 2>&1; then
  FD_BIN="fd"
else
  echo "ERROR: fdfind (or fd) is required" >&2
  exit 1
fi

# Locate bash >= 4 for globstar
BASH_BIN="bash"
if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
  if [ -x /opt/homebrew/bin/bash ]; then
    BASH_BIN="/opt/homebrew/bin/bash"
  elif [ -x /usr/local/bin/bash ]; then
    BASH_BIN="/usr/local/bin/bash"
  else
    echo "ERROR: Bash 4+ is required for shopt -s globstar" >&2
    exit 1
  fi
fi

# 2. Run all four tools, normalise (strip ./ and sort)
(
  cd "${TREE}"
  find . -type f 2>"${OUT}/find.err" | sed 's|^\./||' | sort > "${OUT}/find.txt" || true
  find . -type f -not -path '*/.*' 2>"${OUT}/find_nohidden.err" | sed 's|^\./||' | sort > "${OUT}/find_nohidden.txt" || true

  "${BASH_BIN}" -c '
    shopt -s globstar dotglob nullglob
    for p in **; do
      if [ -f "$p" ]; then
        printf "%s\n" "$p"
      fi
    done
  ' 2>"${OUT}/globstar.err" | sed 's|^\./||' | sort > "${OUT}/globstar.txt"

  "${FD_BIN}" -t f -H . 2>"${OUT}/fd.err" | sed 's|^\./||' | sort > "${OUT}/fd.txt" || true

  python3 -c '
import os
for dirpath, dirnames, filenames in os.walk("."):
    for fn in filenames:
        p = os.path.join(dirpath, fn)
        if os.path.isfile(p):
            print(p[2:] if p.startswith("./") else p)
' 2>"${OUT}/python.err" | sort > "${OUT}/python.txt"
)

echo "=== Line counts ==="
wc -l "${OUT}/find.txt" "${OUT}/find_nohidden.txt" "${OUT}/globstar.txt" "${OUT}/fd.txt" "${OUT}/python.txt"

echo "=== Stderr messages ==="
for f in find find_nohidden globstar fd python; do
  echo "--- ${f}.err ---"
  cat "${OUT}/${f}.err" || true
done

echo "=== Normalised diffs against find.txt ==="
for tool in globstar fd python; do
  echo "--- diff find.txt vs ${tool}.txt ---"
  diff -u "${OUT}/find.txt" "${OUT}/${tool}.txt" || true
done

echo "=== Verify skip-hidden variant (find . -type f -not -path '*/.*') ==="
if grep -qE '(^|/)\.' "${OUT}/find_nohidden.txt"; then
  echo "FAIL: find_nohidden.txt still contains hidden paths!" >&2
  exit 1
fi
FIND_NOHIDDEN_COUNT="$(wc -l < "${OUT}/find_nohidden.txt" | tr -d ' ')"
if [ "${FIND_NOHIDDEN_COUNT}" -ne 50000 ]; then
  echo "FAIL: expected 50000 non-hidden files, got ${FIND_NOHIDDEN_COUNT}" >&2
  exit 1
fi
echo "PASS: find . -type f -not -path '*/.*' returned exactly 50000 non-hidden regular files."

# Verify find.txt vs fd.txt match (when no .gitignore is present and both skip symlinks)
if diff -u "${OUT}/find.txt" "${OUT}/fd.txt" >/dev/null; then
  echo "PASS: find -type f and ${FD_BIN} -t f -H produced identical normalised output (50002 files)."
else
  echo "INFO: find and ${FD_BIN} differed (see diff above)."
fi

# 3. Benchmark with hyperfine if available
if command -v hyperfine >/dev/null 2>&1; then
  echo "=== Hyperfine benchmark (inside ${TREE}) ==="
  (
    cd "${TREE}"
    hyperfine --warmup 2 --runs 5 --ignore-failure \
      "find . -type f" \
      "${BASH_BIN} -c 'shopt -s globstar dotglob nullglob; for p in **; do if [ -f \"\$p\" ]; then printf \"%s\n\" \"\$p\"; fi; done'" \
      "${FD_BIN} -t f -H ." \
      "python3 -c 'import os; [print(os.path.join(d,f)) for d,_,fs in os.walk(\".\") for f in fs if os.path.isfile(os.path.join(d,f))]'"
  )
else
  echo "INFO: hyperfine not installed; skipping benchmark"
fi

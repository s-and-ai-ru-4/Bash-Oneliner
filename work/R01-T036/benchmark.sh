#!/usr/bin/env bash
set -euo pipefail

for tool in hyperfine nproc gzip xargs python3 dd; do
  command -v "$tool" >/dev/null || {
    printf 'Missing required tool: %s\n' "$tool" >&2
    exit 2
  }
done

printf 'Platform: %s\n' "$(. /etc/os-release && printf '%s' "$PRETTY_NAME")"
printf 'CPU count from nproc: %s\n' "$(nproc)"

printf '\nSleep benchmark (five jobs, each sleeps for one second):\n'
hyperfine --warmup 1 --runs 5 \
  --command-name 'parallel (-P 5)' \
  "printf '%s\\n' 1 1 1 1 1 | xargs -n 1 -P 5 sleep" \
  --command-name 'serial (-n 1)' \
  "printf '%s\\n' 1 1 1 1 1 | xargs -n 1 sleep"

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

printf '\nCreating one 50 MB random input and eight copies...\n'
dd if=/dev/urandom of="$tmpdir/source.bin" bs=1000000 count=50 status=none
for i in {1..8}; do
  cp "$tmpdir/source.bin" "$tmpdir/input-$i.bin"
done

printf '\nCompression benchmark (median of three runs):\n'
for jobs in 1 2 4 "$(nproc)"; do
  python3 - "$tmpdir" "$jobs" <<'PY'
import glob
import statistics
import subprocess
import sys
import time

directory, jobs = sys.argv[1:]
files = sorted(glob.glob(directory + "/input-*.bin"))
if len(files) != 8:
    raise SystemExit(f"Expected 8 files, found {len(files)}")

elapsed_runs = []
for _ in range(3):
    for path in glob.glob(directory + "/*.gz"):
        import os
        os.remove(path)
    start = time.monotonic()
    subprocess.run(
        ["xargs", "-0", "-P", jobs, "-n", "1", "gzip", "-kf"],
        input=("\0".join(files) + "\0").encode(),
        check=True,
    )
    elapsed_runs.append(time.monotonic() - start)

print(f"P={jobs}: median {statistics.median(elapsed_runs):.3f}s; runs "
      + ", ".join(f"{value:.3f}s" for value in elapsed_runs))
PY
done

#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import subprocess
import sys
import time

command = "printf '%s\\n' 1 1 1 1 1 | xargs -n 1 -P 5 sleep"
start = time.monotonic()
subprocess.run(["bash", "-c", command], check=True)
elapsed = time.monotonic() - start
print(f"Parallel five-sleep run: {elapsed:.3f}s")
if elapsed >= 2:
    print("Expected the -P 5 run to finish in under 2 seconds", file=sys.stderr)
    sys.exit(1)
PY

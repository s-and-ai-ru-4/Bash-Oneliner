# R01-T047 – What limits how many processes you can start?

Tested on: Ubuntu 24.04, GNU bash 5.2.21 (cloud VM/container). Output of `limits.sh` is in `limits_output.txt`.

| Limit | Value here | What it limits |
|---|---|---|
| `kernel.pid_max` (`/proc/sys/kernel/pid_max`, `sysctl kernel.pid_max`) | 32768 | largest PID number; at most ~32767 processes system-wide |
| `kernel.threads-max` | 64034 | total threads (every process is ≥1 thread) system-wide |
| `ulimit -u` (RLIMIT_NPROC) | 32017 | processes/threads owned by this user (checked at `fork()`) |
| cgroup `pids.max` (v1: `/sys/fs/cgroup/pids/<my cgroup>/pids.max`) | 30349 | tasks in this cgroup/container; `max` means unlimited |

## Which limit applies first here, and why
The smallest number wins. This machine uses cgroup v1, so the pids limit is not at the root
`/sys/fs/cgroup/pids/pids.max` but under this shell's own cgroup (from `/proc/self/cgroup`):
`/sys/fs/cgroup/pids/process_api/cc-shell/pids.max` = **30349**. Comparing:
30349 (cgroup) < 32017 (`ulimit -u`) < 32768 (`pid_max`) < 64034 (`threads-max`).
So the **cgroup pids.max applies first**: the container runtime caps every task in the
container, regardless of user — even root, who ignores `ulimit -u`. Without the cgroup,
`ulimit -u` would be next for a normal user, and `pid_max` for root.

`sysctl -n kernel.pid_max` and `/proc/sys/kernel/pid_max` always match: sysctl just reads the
same `/proc/sys` file (`kernel.pid_max` ↔ `kernel/pid_max`); `check.sh` asserts this.

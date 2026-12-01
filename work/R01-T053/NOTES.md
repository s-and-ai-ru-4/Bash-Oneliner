# R01-T053: Comparing CPU Counts (`/proc/cpuinfo`, `lscpu`, `nproc`, and Cgroups)

## Measured Counts on Ubuntu 26.04.1 LTS (`ubuntu-latest`)

| Source / Command | Default Runner | Under `taskset -c 0` | Meaning |
|---|---|---|---|
| `grep -c '^processor' /proc/cpuinfo` | `4` | `4` | Kernel-enumerated logical CPUs visible to the VM |
| `lscpu` (`CPU(s):`) | `4` | `4` | Online/present logical CPUs from `/sys/devices/system/cpu` + `/proc/cpuinfo` |
| `nproc` | `4` | `1` | Processing units available to the current process (respects `sched_getaffinity` and cgroup CPU quotas) |
| `nproc --all` | `4` | `4` | Total installed/configured processing units on the system |
| `/sys/fs/cgroup/cpu.max` | `not present` (inside VM root) | `not present` | Cgroup v2 CPU bandwidth quota (`$MAX $PERIOD`, e.g., `200000 100000` = 2 CPUs) when running in a throttled container |

## Files Read by `lscpu` (`strace -y -e trace=openat lscpu`)

Running `strace -y -e trace=openat lscpu` on Ubuntu 26.04.1 LTS shows `lscpu` opening a directory fd on `/sys/devices/system/cpu` and `/proc`, then reading CPU topology and info files relative to those fds:

```text
openat(AT_FDCWD<...>, "/sys/devices/system/cpu", O_RDONLY|O_CLOEXEC) = 3</sys/devices/system/cpu>
openat(3</sys/devices/system/cpu>, "kernel_max", O_RDONLY|O_CLOEXEC) = 4</sys/devices/system/cpu/kernel_max>
openat(3</sys/devices/system/cpu>, "possible", O_RDONLY|O_CLOEXEC) = 4</sys/devices/system/cpu/possible>
openat(3</sys/devices/system/cpu>, "present", O_RDONLY|O_CLOEXEC) = 4</sys/devices/system/cpu/present>
openat(3</sys/devices/system/cpu>, "online", O_RDONLY|O_CLOEXEC) = 4</sys/devices/system/cpu/online>
openat(AT_FDCWD<...>, "/proc", O_RDONLY|O_CLOEXEC) = 4</proc>
openat(4</proc>, "cpuinfo", O_RDONLY)   = 5</proc/cpuinfo>
openat(3</sys/devices/system/cpu>, "vulnerabilities", O_RDONLY|O_CLOEXEC) = 5</sys/devices/system/cpu/vulnerabilities>
```

Without `-y`, `strace -e trace=openat lscpu` prints the relative path arguments (`openat(3, "online", ...)`, `openat(4, "cpuinfo", ...)`).

## Why `nproc` Can Show Fewer CPUs Than `/proc/cpuinfo`

1. **Cgroup CPU quotas (e.g., GitHub Codespaces, Docker, Kubernetes):** Inside a container with cgroup v2 `/sys/fs/cgroup/cpu.max` set to e.g. `200000 100000` (2.0 CPUs) on an 8-core host, `/proc/cpuinfo` and `lscpu` still report all 8 host logical CPUs, and `nproc --all` reports 8, whereas GNU coreutils `nproc` (v9.1+) reads the cgroup CPU quota/cpuset limits and returns `2` (or `floor`/`ceil` of usable quota) so build tools like `make -j$(nproc)` do not oversubscribe the container.
2. **CPU affinity (`taskset` / `cpuset`):** As verified above (`taskset -c 0 nproc` -> `1`, while `taskset -c 0 nproc --all` -> `4`), `nproc` calls `sched_getaffinity(2)` and counts only CPUs in the current process's affinity mask, whereas `/proc/cpuinfo` and `nproc --all` ignore per-process affinity.

## Verification

`bash work/R01-T053/check.sh` passed on Ubuntu 26.04.1 LTS, asserting `/proc/cpuinfo` (`4`) == `lscpu CPU(s)` (`4`) and `nproc` (`4`) <= `nproc --all` (`4`).

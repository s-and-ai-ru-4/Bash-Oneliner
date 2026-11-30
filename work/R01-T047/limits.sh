#!/usr/bin/env bash
# Print every limit on the number of processes, from kernel down to this shell.
set -u
cg=n/a
# cgroup v2: "0::/path"; v1: "N:pids:/path" -> look at this process's own cgroup, then the root
v2=$(awk -F: '$1=="0"{print $3}' /proc/self/cgroup)
v1=$(awk -F: '$2=="pids"{print $3}' /proc/self/cgroup)
for f in "/sys/fs/cgroup${v2}/pids.max" "/sys/fs/cgroup/pids${v1}/pids.max" \
         /sys/fs/cgroup/pids.max /sys/fs/cgroup/pids/pids.max; do
  [[ -r $f ]] && { cg=$(<"$f"); break; }
done
printf '%-28s %-12s %s\n' "LIMIT" "VALUE" "SCOPE"
printf '%-28s %-12s %s\n' "kernel.pid_max" "$(cat /proc/sys/kernel/pid_max)" "highest PID number system-wide"
printf '%-28s %-12s %s\n' "kernel.threads-max" "$(cat /proc/sys/kernel/threads-max)" "total threads system-wide"
printf '%-28s %-12s %s\n' "ulimit -u (RLIMIT_NPROC)" "$(ulimit -u)" "processes per user (this shell + children)"
printf '%-28s %-12s %s\n' "cgroup pids.max" "$cg" "tasks in this cgroup/container"

# R01-T059: Where does `last reboot` get its data?

## Environment Investigated

- **OS:** Ubuntu 24.04.5 LTS (`aarch64` Linux Docker container)
- **Shell:** GNU bash, version 5.2.21(1)-release (`aarch64-unknown-linux-gnu`)
- **Tools:** `last` (`util-linux 2.39.3`), `utmpdump` (`util-linux 2.39.3`), `uptime` (`procps-ng 4.0.4`), `who` (`GNU coreutils 9.4`), `file` (`file-5.45`)

## Command Reference and Observed Output

| Command | Option / Argument | Meaning | Observed Output (Ubuntu 24.04.5 LTS container) |
|---|---|---|---|
| `last reboot` | `reboot` pseudo-user | Lists system reboot records from `/var/log/wtmp` | Empty list followed by `wtmp begins Mon Nov 30 18:18:19 2026` |
| `last -x` | `-x` | Includes system shutdown entries and runlevel changes alongside logins/boots | Empty list followed by `wtmp begins Mon Nov 30 18:18:19 2026` |
| `last -F -n 5` | `-F`, `-n 5` | Prints full login/logout dates and times, limited to the 5 most recent entries | Empty list followed by `wtmp begins Mon Nov 30 18:18:19 2026` |
| `file /var/log/wtmp` | `/var/log/wtmp` | Inspects the file type of the `wtmp` log | `/var/log/wtmp: empty` (0 bytes in minimal container); `data` on populated binary `wtmp` |
| `utmpdump /var/log/wtmp` | `/var/log/wtmp` | Dumps binary `utmp`/`wtmp` records in human-readable bracketed text | `Utmp dump of /var/log/wtmp` (no records in 0-byte container log) |
| `uptime -s` | `-s` (`--since`) | Prints the system boot timestamp as `YYYY-MM-DD HH:MM:SS` | `2026-11-30 18:10:46` |
| `who -b` | `-b` (`--boot`) | Prints the time of the last system boot | `         system boot  Nov 30 18:10` |
| `journalctl --list-boots` | `--list-boots` | Lists recorded boots from the systemd journal | `journalctl: command not found` (minimal container without `systemd`) |

## `last` Results and `wtmp begins`

Running `last reboot`, `last -x`, and `last -F -n 5` inside the Ubuntu 24.04.5 LTS container produced:

```text
$ last reboot

wtmp begins Mon Nov 30 18:18:19 2026

$ last -x

wtmp begins Mon Nov 30 18:18:19 2026

$ last -F -n 5

wtmp begins Mon Nov 30 18:18:19 2026
```

### What `wtmp begins` means

`last` reads `/var/log/wtmp` backwards from the newest record to the oldest and always finishes with a footer line `wtmp begins <timestamp>`. In this container, `/var/log/wtmp` was `0` bytes (no `BOOT_TIME`, shutdown, or login records had been written because the container has no `init`/`systemd` writing boot/login records), so `last` printed no entry rows and displayed the `wtmp` start timestamp (`Mon Nov 30 18:18:19 2026`). On systems with log rotation (`logrotate`), `wtmp begins` marks when the current `/var/log/wtmp` file started recording history.

## Why `last` Depends on `/var/log/wtmp` and Evidence It Is Binary

`last` does not query the kernel directly for uptime or boot time; instead, it parses fixed-size binary `struct utmpx` records stored in `/var/log/wtmp` (typically appended at boot, shutdown, runlevel change, and login/logout). Because of this:
- If `/var/log/wtmp` is empty, missing, rotated, or permissions-restricted, `last reboot` cannot show earlier boots (or any boots at all).
- Inspecting `/var/log/wtmp` in the container:

```text
$ ls -la /var/log/wtmp
-rw-rw-r-- 1 root utmp 0 Nov 10 14:46 /var/log/wtmp
$ file /var/log/wtmp
/var/log/wtmp: empty
$ utmpdump /var/log/wtmp
Utmp dump of /var/log/wtmp
```

To verify the binary format safely without modifying `/var/log/wtmp`, a single `BOOT_TIME` (`[2]`) record was converted into a temporary file `/tmp/sample.wtmp` using `utmpdump -r` and inspected:

```text
$ ls -la /tmp/sample.wtmp
-rw-r--r-- 1 root root 400 Nov 30 18:34 /tmp/sample.wtmp
$ file /tmp/sample.wtmp
/tmp/sample.wtmp: data
$ utmpdump /tmp/sample.wtmp
Utmp dump of /tmp/sample.wtmp
[2] [00000] [~~  ] [reboot  ] [~           ] [6.8.0-generic       ] [0.0.0.0        ] [2026-11-30T18:10:46,000000+00:00]
$ last -f /tmp/sample.wtmp reboot
reboot   system boot  6.8.0-generic    Mon Nov 30 18:10   still running

sample.wtmp begins Mon Nov 30 18:10:46 2026
```

Each `utmpx` record is a fixed-width 400-byte binary struct on 64-bit Linux (`file` identifies it as `data` rather than plain text), and `utmpdump` decodes those binary structs into readable fields.

## Comparing `uptime -s`, `who -b`, and `journalctl --list-boots`

| Command | Data Source | Output Granularity | Behavior When `/var/log/wtmp` Is Empty |
|---|---|---|---|
| `last reboot` | `/var/log/wtmp` (historical binary log) | Minute precision (`-F` shows seconds) across multiple historical boots | Shows no boots, only `wtmp begins ...` |
| `uptime -s` | Kernel `/proc/uptime` + current clock (`procps-ng`) | Second precision (`YYYY-MM-DD HH:MM:SS`) for current boot only | Still prints boot timestamp (`2026-11-30 18:10:46`) |
| `who -b` | `/var/run/utmp` (`BOOT_TIME`), with kernel boot-time fallback in GNU coreutils 9.4+ (`gnulib` `read_utmp`) | Minute precision (`Nov 30 18:10`) for current boot only | In Ubuntu 24.04 (`coreutils 9.4`), `who -b` still prints `system boot ...` even when `/var/run/utmp` is absent (`ENOENT`); passing an explicit empty file (`who -b /var/log/wtmp`) outputs nothing |
| `journalctl --list-boots` | `systemd-journald` binary journal files | Full timestamps + boot IDs across persisted boots | Unavailable without `systemd` (`journalctl: command not found` in minimal container) |

### Key takeaways
- Use `last reboot` when you want **historical** reboots and shutdowns (assuming `/var/log/wtmp` is populated and not yet rotated).
- Use `uptime -s` or `who -b` when you only need the **current** system's last boot time. Note that `who -b` traditionally depends on `/var/run/utmp` (and outputs nothing on older `who` versions or when given an empty file like `who -b /var/log/wtmp`), whereas GNU coreutils `9.4` on Ubuntu 24.04 falls back to kernel boot time when `/var/run/utmp` is missing (confirmed via `strace`: `/var/run/utmp` returned `ENOENT`, yet `who -b` still printed `system boot  Nov 30 18:10`).
- Use `journalctl --list-boots` on `systemd`-based hosts with persistent journaling enabled to inspect multiple past boots independently of `/var/log/wtmp`.

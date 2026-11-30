# R01-T028: Document `who` and Its Data Source

**Student:** Vishnu Kumawat (2601010389)  
**Task:** R01-T028 · 3 of 5  
**Repository:** `s-and-ai-ru-4/Bash-Oneliner`  
**Item:** `who` (README.md L2428)  

---

## 1. Options Reference Table

| Option | Meaning | Real Command Output | Notes |
|---|---|---|---|
| `who` | Show currently logged in users (default: short format) | *(No output if no interactive tty/login sessions)* | Default fields: username, line/tty, login time, remote host. |
| `who -b` | Time of last system boot (`--boot`) | `system boot 2026-11-28 23:52` | Extracts the `BOOT_TIME` record from `utmp`/`utmpx`. |
| `who -q` | Quick count of logged in users (`--count`) | `# users=0` | Lists all active login usernames followed by the total user count. |
| `who -u` | List users with idle time and PID (`--users`) | *(Empty if no interactive login session)* | Shows idle time (`.` if <1 min, `old` if >24 hrs) and session PID. |
| `who -H` | Print column headings (`--heading`) | `NAME LINE TIME COMMENT` | Adds descriptive headers above the fields. |
| `who -a` | All information (`--all`) | `system boot 2026-11-28 23:52` (or run-level) | Equivalent to `-b -d -l -p -r -t -T -u` in GNU who. |

---

## 2. Where `who` Gets Its Data (`utmp` / `utmpx`)

### Data Source File Location
`who` does not probe running processes directly. Instead, it reads a structured binary database maintained by the operating system and login daemons:
- **Linux:** `/var/run/utmp` (symlinked to `/run/utmp` on modern systemd distributions).
- **macOS / BSD:** `/var/run/utmpx`.

### Evidence
1. **`man who` (macOS / BSD FILES section):**
   ```
   FILES
        /var/run/utmpx
   ```
   *By default, who gathers information from the file /var/run/utmpx.*

2. **GNU `who --help`:**
   ```
   If FILE is not specified, use /var/run/utmp (or /var/run/utmpx). /var/log/wtmp as FILE is common.
   ```

3. **`strace who` (on Linux systems):**
   ```
   openat(AT_FDCWD, "/var/run/utmp", O_RDONLY|O_CLOEXEC) = 3
   fstat(3, {st_mode=S_IFREG|0664, st_size=1536, ...}) = 0
   read(3, ... utmp struct entries ...)
   ```

### Why `utmp` is Often Empty in Containers
In Docker / Kubernetes container environments, running `who` frequently produces empty output or `# users=0`. This occurs because:
1. **No Login Daemons:** Containers do not boot a full init system (`systemd`/`sysvinit`) or run `getty`, `login`, or `sshd` daemons that write to `utmp`.
2. **Direct Process Execution:** Containers launch processes directly via kernel namespaces (e.g. `docker exec -it <container> bash`). These sessions are allocated pseudo-terminals (`pty`), but they bypass the standard PAM/login stack (`pututline(3)` / `updwtmp(3)`), leaving `/run/utmp` empty.
3. **Ephemeral `/run` Filesystem:** Most container images use an empty tmpfs mount for `/run` and do not initialize a persistent `utmp` database.

---

## 3. Comparison: `who -b` vs `uptime -s`

| Attribute | `who -b` | `uptime -s` (Linux / procps) |
|---|---|---|
| **Primary Data Source** | `utmp` database (`/run/utmp` or `/var/run/utmpx`) | Kernel `/proc/uptime` or `/proc/stat` (`btime`) |
| **Output Format** | `system boot  2026-11-28 23:52` | `2026-11-28 23:52:12` (includes seconds) |
| **Portability** | Standard POSIX / UNIX (available on GNU, BSD, macOS) | Linux specific (procps-ng); macOS `uptime` lacks `-s` |
| **Failure Mode** | If `utmp` is missing, corrupted, or unwritten (common in containers), `who -b` outputs nothing | Reads directly from the kernel uptime counter, working even when `utmp` is empty |

---

## 4. Automated Verification

Automated checks are implemented in `work/R01-T028/check.sh` and `work/R01-T028/test.bats`.
- Executes all documented options (`who`, `who -b`, `who -q`, `who -u`, `who -H`, `who -a`).
- Compares boot time reporting across utilities.
- Validates the `README.md` entry at line 2428.

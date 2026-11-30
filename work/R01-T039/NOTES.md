# R01-T039: Background Jobs, Job IDs, PIDs, and `set -m`

**Environment:** macOS (Darwin 27.2.0 arm64), GNU bash `3.2.57(1)-release`, `/usr/bin/script`.

---

## 1. Interactive Shell Lab (`session.log`)

Recorded with `script -q work/R01-T039/session.log bash --norc --noprofile -i`:

1. Started two background jobs with `sleep 100 &` (`[1] 36341`, `[2] 36342`).
2. Started `sleep 200` in the foreground and pressed `Ctrl-Z` (`^Z`) to suspend it (`[3]+ Stopped sleep 200`).
3. Ran `jobs -l`:
   ```text
   [1]  36341 Running                 sleep 100 &
   [2]- 36342 Running                 sleep 100 &
   [3]+ 36347 Suspended: 18           sleep 200
   ```
4. Resumed job 3 in the background with `bg` (`[3]+ sleep 200 &`).
5. Terminated job 2 with `kill %2` (`[2]- 36342 Terminated: 15 sleep 100`).
6. Detached job 1 from the shell's job table with `disown %1` (it continues running outside `jobs -l`).
7. Brought job 3 back to the foreground with `fg %3` and terminated it with `Ctrl-C` (`^C`).

---

## 2. Explaining `+`, `-`, and the Columns of `jobs -l`

### Markers (`+` and `-`)
- **`+` (current job):** Marks the most recently backgrounded or stopped job (and the default target for `fg`, `bg`, `disown`, or `kill %+` when no job spec is given).
- **`-` (previous job):** Marks the job that would become the current job (`+`) if the current job finishes or is removed (targetable with `%-`).
- Older jobs have neither marker.

### Columns of `jobs -l`
| Column | Example | Meaning |
|---|---|---|
| 1. Job ID & marker | `[3]+` | Shell-local job number in brackets, followed by `+`, `-`, or space |
| 2. PID | `36347` | OS process ID of the job's process (included because of `-l`) |
| 3. Status | `Running`, `Suspended: 18`, `Terminated: 15` | Current job state (plus signal number when stopped/terminated) |
| 4. Command | `sleep 200 &` | Command line launched for the job (`&` indicates backgrounded) |

---

## 3. Running `jobs` in a Script: With vs. Without `set -m`

- **Without `set -m` (non-interactive script default):**
  - Job control (`monitor` mode) is off.
  - Backgrounded commands (`&`) share the script's process group and cannot be controlled with `fg` or `bg` (`fg: no job control`).
  - Furthermore, if `jobs` is invoked in a subshell (e.g. `(jobs -l)` or a separate child shell), its output is **empty** because a subshell has its own empty job table rather than the parent shell's jobs.
- **With `set -m` (monitor mode enabled):**
  - Bash enables job control inside the script, assigning each background job its own process group and allowing job-spec builtins (`fg`, `bg`, `kill %1`, `disown %1`) to manage jobs by `%N`.
  - `work/R01-T039/check.sh` uses `set -m`, starts two `sleep 100 &` jobs, asserts `jobs -l` lists 2 PIDs, and kills both jobs via an `EXIT` trap and `kill %1 %2` so no leftover `sleep` processes remain.

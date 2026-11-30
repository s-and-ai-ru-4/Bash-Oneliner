# R01-T060: Portable 'N days ago' across Linux and macOS

## Why `date -d` is not portable

- **GNU `date`** (`GNU coreutils`) implements `-d` / `--date=STRING` for natural-language relative time parsing, e.g. `date -d "1 day ago" +"%F %H:%M:%S"`, and supports `--version`.
- **BSD / macOS `date`** does **not** accept GNU's `-d` relative string syntax or `--version` (`date: illegal option -- d` / `date: illegal option -- -`). Instead, BSD `date` adjusts date components with `-v`, e.g. `date -v-1d +"%F %H:%M:%S"`.
- Similarly, GNU `date` rejects BSD's `-v` flag (`date: invalid option -- 'v'`).

### Observed platform comparison

| Environment | Command | Observed Output |
|---|---|---|
| Ubuntu 24.04.5 LTS (`GNU coreutils 9.4`, `UTC`) | `date -d "1 day ago" +"%F %H:%M:%S"` | `2026-11-29 18:51:29` |
| Ubuntu 24.04.5 LTS (`GNU coreutils 9.4`) | `date -v-1d +"%F %H:%M:%S"` | `date: invalid option -- 'v'` (exit 1) |
| macOS 27.2.1 (`BSD date`, `IST`) | `date -v-1d +"%F %H:%M:%S"` | `2026-11-30 00:21:05` |
| macOS 27.2.1 (`BSD date`) | `date -d "1 day ago" +"%F %H:%M:%S"` | `date: illegal option -- d` (exit 1) |

## Portable wrapper: `work/R01-T060/days_ago.sh`

1. Validates that exactly 1 argument is passed and that it is a non-negative integer (`'' | *[!0-9]*` rejected with an error on `stderr` and non-zero exit).
2. Detects GNU `date` via `date --version >/dev/null 2>&1` and runs `date -d "${days} days ago" +%F`.
3. Otherwise probes BSD `date` via `date -v-0d >/dev/null 2>&1` and runs `date -v-"${days}"d +%F`.
4. Fails explicitly with an error message and non-zero exit if neither GNU nor BSD `date` is present (never silently falls back to an incorrect calculation).

## Timezone and Daylight Saving Time (DST) findings

Testing `TZ=America/New_York` across 2026 DST transitions (`2026-03-08` spring-forward 23-hour day; `2026-11-01` fall-back 25-hour day) produced identical behavior on both GNU `date` (`coreutils 9.4`) and macOS BSD `date`:

| Transition Case (`TZ=America/New_York`) | Calendar-day subtraction (`1 day ago` / `-v-1d`) | Fixed `86400s` subtraction (`86400 seconds ago` / `-v-86400S`) |
|---|---|---|
| `2026-03-09 00:30:00` (after spring-forward) | `2026-03-08 00:30:00 EST -0500` | `2026-03-07 23:30:00 EST -0500` (**off by 1 calendar day**) |
| `2026-03-09 02:30:00` (non-existent `02:30` on `2026-03-08`) | `2026-03-08 03:30:00 EDT -0400` (hour shifts +1h) | — |
| `2026-11-02 00:30:00` (after fall-back) | `2026-11-01 00:30:00 EDT -0400` | `2026-11-01 01:30:00 EDT -0400` (hour shifts +1h) |

### Implications for `days_ago.sh`

- **Calendar days vs 86,400 seconds:** Subtracting a fixed `86,400 * N` seconds breaks on DST spring-forward days (e.g., `2026-03-09 00:30` minus `86,400s` lands on `2026-03-07` instead of `2026-03-08`). Both GNU `date -d "${N} days ago"` and BSD `date -v-"${N}"d` adjust the calendar day directly, matching Python's `datetime.date.today() - datetime.timedelta(days=N)`.
- **Why `%F` hides hour shifts:** Printing only `%F` (`YYYY-MM-DD`) avoids displaying wall-clock hour shifts like `02:30` → `03:30` on spring-forward days.
- **Remaining edge cases:** The output still depends on the process's local timezone (`TZ`)—for example, `2026-12-01 00:21 IST` (`1 day ago` = `2026-11-30`) vs `2026-11-30 18:51 UTC` (`1 day ago` = `2026-11-29`) at the exact same instant—and if a test invokes `days_ago.sh` just before midnight (`23:59:59`) and Python just after (`00:00:00`), the calendar day can differ by 1.

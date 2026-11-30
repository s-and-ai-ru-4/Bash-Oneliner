# R01-T042: Make 'sort a row' work without `gawk`

**Student:** Ishtaa Arora (2601010163)  
**Task:** R01-T042 · 1 of 5  
**Repository:** `s-and-ai-ru-4/Bash-Oneliner`  
**Source Entry:** `README.md` L979–982 (`##### Sort a row`)  
**Environments Tested:**
- Alpine Linux container (`podman`, BusyBox `v1.37.0`, `GNU Awk 5.3.2`, `mawk 1.3.4`, GNU `coreutils`)
- macOS Darwin arm64 (`GNU Awk 5.4.2`, `mawk 1.3.4-20260302`, Apple `awk version 20200816`)

---

## 1. Original `README.md` Command & Why It Fails Outside GNU `awk`

Original command (`README.md` L981):

```bash
awk ' {split( $0, a, "\t" ); asort( a ); for( i = 1; i <= length(a); i++ ) printf( "%s\t", a[i] ); printf( "\n" ); }'
```

`asort(a)` is a GNU `awk` (`gawk`) extension and is not part of POSIX `awk`. Running the command on `'1\t40\t35\t12\t23'` across implementations:

| Implementation | Version | Exit Code | Result / Error Output |
|---|---|---|---|
| `gawk` | `GNU Awk 5.3.2` (Linux) / `5.4.2` (macOS) | `0` | `1\t12\t23\t35\t40\t` |
| `mawk` | `mawk 1.3.4` | `2` | `mawk: line 2: function asort never defined` |
| `busybox awk` | `BusyBox v1.37.0` | `1` | `awk: cmd. line:1: Call to undefined function` |
| BSD `/usr/bin/awk` | `awk version 20200816` (macOS) | `2` | `/usr/bin/awk: calling undefined function asort` |

> Note: The original command also calls `length(a)` on an array. Capturing `n = split($0, a, "\t")` avoids relying on array `length()` for strict POSIX `awk` compatibility.

---

## 2. Trailing Tab in `gawk` Output (`cat -A`) & Decision

Piping the `gawk` output to `cat -A` (GNU coreutils) reveals a trailing tab (`^I`) before the end-of-line (`$`):

```text
$ printf '1\t40\t35\t12\t23\n' | gawk ' {split( $0, a, "\t" ); asort( a ); for( i = 1; i <= length(a); i++ ) printf( "%s\t", a[i] ); printf( "\n" ); }' | cat -A
1^I12^I23^I35^I40^I$
```

*(On macOS BSD `cat`, which does not implement `-A`, `cat -vet` produces the identical `1^I12^I23^I35^I40^I$`.)*

### Why it happens
The loop `for( i = 1; i <= length(a); i++ ) printf( "%s\t", a[i] ); printf( "\n" );` unconditionally prints `\t` after every element — including the final element (`40`) — before printing `\n`.

### Decision: **Drop the trailing tab**
We chose **not** to keep the trailing tab in the portable versions:
1. **Input/output symmetry:** The input `'1\t40\t35\t12\t23'` contains 5 fields separated by 4 tabs, with no trailing tab.
2. **Downstream safety:** A trailing tab creates a spurious empty 6th field if piped into `awk`, `cut`, or `paste`.
3. **Consistency with `paste -sd '\t'`:** The pipeline `tr '\t' '\n' | sort -n | paste -sd '\t'` joins values with tabs *between* fields and outputs `1^I12^I23^I35^I40$` (no trailing tab).

When `work/R01-T042/check.sh` compares the original `gawk` command against the portable versions, it first verifies the raw `gawk` output has the trailing `^I$` and then normalizes it (`sed 's/\t$//'`) before checking byte-for-byte equality across all 3 test rows.

---

## 3. Two Portable Versions

### Version A: POSIX `awk` Insertion Sort (`work/R01-T042/sort_row.awk`)

```awk
{
    n = split($0, a, "\t")
    if (n == 0) {
        printf "\n"
        next
    }
    for (i = 2; i <= n; i++) {
        key = a[i]
        j = i - 1
        while (j >= 1 && a[j] + 0 > key + 0) {
            a[j + 1] = a[j]
            j--
        }
        a[j + 1] = key
    }
    for (i = 1; i <= n; i++) {
        printf "%s%s", a[i], (i < n ? "\t" : "\n")
    }
}
```

Key properties:
- Uses `n = split($0, a, "\t")` instead of `asort(a)` and `length(a)`.
- Forces numeric comparison via `+ 0` (`a[j] + 0 > key + 0`), matching `sort -n` and `gawk`'s numeric-string `asort` order (`1 < 3 < 12 < 20 < 100`).
- Emits `"\t"` between elements and `"\n"` after the last element (no trailing tab).
- Processes multi-row input line by line.

### Version B: `tr '\t' '\n' | sort -n | paste -sd '\t'`

```bash
printf '1\t40\t35\t12\t23\n' | tr '\t' '\n' | sort -n | paste -sd '\t' -
```

Two practical portability notes observed during testing:
1. **BSD/macOS `paste` requires `-`:** GNU/BusyBox `paste -sd '\t'` defaults to stdin, whereas macOS BSD `paste -sd '\t'` without `-` exits with `usage: paste [-s] [-d delimiters] file ...`. Passing `-` (`paste -sd '\t' -`) works identically on GNU, BusyBox, and BSD `paste`.
2. **Single-row scope:** `tr '\t' '\n'` turns tabs into newlines, so piping multiple rows directly into `tr | sort -n | paste -sd '\t'` merges all rows into one sorted line. For multi-row input, run the pipeline per row (e.g. inside `while IFS= read -r row; do ... done`).

---

## 4. Verification Across 3 Test Rows (`work/R01-T042/check.sh`)

Test rows:
1. `1\t40\t35\t12\t23` → `1\t12\t23\t35\t40`
2. `100\t20\t3\t12\t1` → `1\t3\t12\t20\t100` (multi-digit numeric order)
3. `-5\t10\t0\t10\t-12` → `-12\t-5\t0\t10\t10` (negatives, zero, duplicates)

`bash work/R01-T042/check.sh` passed on both:
- **Alpine Linux container** (`gawk` 5.3.2, `mawk` 1.3.4, `busybox awk` v1.37.0, GNU `cat -A`, `tr`, `sort`, `paste`)
- **macOS Darwin arm64** (`gawk` 5.4.2, `mawk` 1.3.4, Apple `awk` 20200816, `tr`, `sort`, BSD `paste -sd '\t' -`)

---

## 5. Repository Change

Updated `README.md` (L979–985) to:
- Add a comment stating `asort` requires GNU `awk` (and fails on `mawk`, `busybox awk`, and BSD `awk`, and prints a trailing tab).
- Provide the portable single-row alternative `tr '\t' '\n' | sort -n | paste -sd '\t' -`.

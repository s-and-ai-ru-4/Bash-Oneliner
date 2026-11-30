# R01-T044: `LC_ALL=C` Sort Order & Speed Benchmark

**Environment:** macOS (Darwin 27.2.0 arm64), GNU bash 3.2.57, BSD `sort` / `grep`, `hyperfine 2.0.0`.
**Available locales tested:** `C`, `C.UTF-8`, `en_US.UTF-8` (`locale -a`).

---

## 1. Sort Order Comparison: `'apple Banana _x éclair Zebra 10 9'`

Command run:
```bash
printf '%s\n' apple Banana _x éclair Zebra 10 9 | LC_ALL=C sort | tr '\n' ' '; echo
printf '%s\n' apple Banana _x éclair Zebra 10 9 | LC_ALL=C.UTF-8 sort | tr '\n' ' '; echo
printf '%s\n' apple Banana _x éclair Zebra 10 9 | LC_ALL=en_US.UTF-8 sort | tr '\n' ' '; echo
```

| Locale | Sorted order |
|---|---|
| `LC_ALL=C` | `10 9 Banana Zebra _x apple éclair` |
| `LC_ALL=C.UTF-8` (macOS) | `10 9 Banana Zebra _x apple éclair` |
| `LC_ALL=en_US.UTF-8` | `_x 10 9 apple Banana éclair Zebra` |

### Why they differ
- **`LC_ALL=C`** compares raw byte values (ASCII/UTF-8 codepoint order):
  - Digits (`'1'` = `0x31`, `'9'` = `0x39`) come first: `10` before `9` because `'1' < '9'` lexicographically.
  - Uppercase ASCII (`'B'` = `0x42`, `'Z'` = `0x5A`) comes before underscore (`'_'` = `0x5F`).
  - Underscore (`0x5F`) comes before lowercase ASCII (`'a'` = `0x61`).
  - Non-ASCII UTF-8 bytes (`'é'` starts with `0xC3`) come last.
- **`LC_ALL=en_US.UTF-8`** uses Unicode/locale collation rules:
  - Punctuation/symbols (`_x`) sort before digits (`10`, `9`).
  - Letters are collated case-insensitively at the primary level and accents are grouped with their base letter (`apple`, `Banana`, `éclair`, `Zebra`).
- Note: On macOS, `C.UTF-8` uses codepoint/byte-order collation rather than linguistic collation, so `en_US.UTF-8` demonstrates the full UTF-8 linguistic collation behavior.

### Short `'B'`, `'a'`, `'_'` example (added to `README.md`)
```bash
printf '%s\n' B a _ | LC_ALL=C sort          # B, _, a
printf '%s\n' B a _ | LC_ALL=en_US.UTF-8 sort # _, a, B
```

---

## 2. `hyperfine` Benchmarks on 1,000,000 Lines

Test file generation:
```bash
awk 'BEGIN {
  words[0]="apple"; words[1]="Banana"; words[2]="_x"; words[3]="éclair";
  words[4]="Zebra"; words[5]="10"; words[6]="9"; words[7]="word";
  words[8]="Alpha"; words[9]="omega";
  for (i=0; i<1000000; i++) print words[i%10] " line_" (i*7919 % 100000)
}' > /tmp/r01_t044_1m.txt
```

### `sort` (1,000,000 lines, `--warmup 2 --runs 5 --shell=default`)

| Command | Mean Wall Time [ms] | Change | Factor |
|:---|---:|---:|:---|
| `LC_ALL=C sort /tmp/r01_t044_1m.txt > /dev/null` | 269.1 ± 5.0 | | |
| `LC_ALL=en_US.UTF-8 sort /tmp/r01_t044_1m.txt > /dev/null` | 2167.4 ± 45.0 | +705.5% | (8.1x slower) |

`LC_ALL=C` makes `sort` **8.1x faster** because byte-wise `memcmp`/comparison avoids decoding UTF-8 and computing multi-level Unicode collation keys for every line.

### `grep -i word` (1,000,000 lines, `--warmup 2 --runs 5 --shell=default`)

| Command | Mean Wall Time [ms] | Change | Factor |
|:---|---:|---:|:---|
| `LC_ALL=C grep -i word /tmp/r01_t044_1m.txt > /dev/null` | 188.4 ± 3.9 | | |
| `LC_ALL=en_US.UTF-8 grep -i word /tmp/r01_t044_1m.txt > /dev/null` | 185.7 ± 8.5 | -1.4% | |

On macOS BSD `grep`, an ASCII fixed-string `-i` pattern (`word`) runs at virtually identical speed under `C` and `en_US.UTF-8` (within noise, ~186–188 ms), whereas complex regexes or GNU `grep` multibyte bracket expressions typically see larger `LC_ALL=C` speedups.

---

## 3. Case Where `LC_ALL=C` Breaks Non-ASCII Text Handling

Under `LC_ALL=C`, every byte is treated as a separate 1-byte character and non-ASCII bytes are not recognized as letters:

```bash
$ LC_ALL=en_US.UTF-8 bash -c 's="éclair"; echo ${#s}'
6
$ LC_ALL=C bash -c 's="éclair"; echo ${#s}'
7

$ printf '%s\n' 'éclair' | LC_ALL=en_US.UTF-8 tr '[:lower:]' '[:upper:]'
ÉCLAIR
$ printf '%s\n' 'éclair' | LC_ALL=C tr '[:lower:]' '[:upper:]'
éCLAIR
```

- `${#s}` returns `7` instead of `6` because `é` (`U+00E9`) is encoded as 2 UTF-8 bytes (`0xC3 0xA9`).
- `tr '[:lower:]' '[:upper:]'` leaves `é` lowercase (`éCLAIR`) because `[:lower:]` in the `C` locale only matches ASCII `a-z`.

---

## 4. When Scripts Should Set `LC_ALL=C`

**Set `LC_ALL=C` when:**
- Processing **ASCII/machine-readable data** (logs, IPs, hashes, CSV IDs, `sort`, `join`, `comm`, `uniq`) where byte-order sorting is desired and 5–10x faster.
- Parsing **CLI tool output** (dates, error messages, decimal numbers with `.` instead of `,`) so scripts behave deterministically regardless of the user's system locale.
- Using character ranges like `[A-Z]` or `[a-z]` in `grep`/`sed`/`awk` where locale collation could otherwise include unexpected characters.

**Do NOT set `LC_ALL=C` when:**
- Processing **human-language UTF-8 text** where character counts (`${#var}`, `wc -m`), case conversion (`tr`), or dictionary/linguistic sort order matter.
- User-facing output or filenames need proper Unicode handling.

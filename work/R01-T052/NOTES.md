# R01-T052: Portability of `\s` and CRLF Blank Lines in `sed`

## Fixture (`work/R01-T052/fixture.txt`)

9 lines containing normal text, truly empty line, spaces-only, tabs-only, spaces+tabs, CRLF blank (`\r\n`), CRLF with spaces (`  \r\n`), and a CRLF text line (`gamma\r\n`). Viewed with `cat -A` on Ubuntu 26.04.1 LTS:

```text
alpha$
$
   $
^I^I$
 ^I $
^M$
  ^M$
beta$
gamma^M$
```

## Comparison Table

| Form | GNU `sed` 4.9 (Ubuntu 26.04.1) | BusyBox `sed` 1.37.0 (Ubuntu / glibc) | BSD `sed` (macOS Darwin 27.2) | POSIX Behavior & Notes |
|---|---|---|---|---|
| `sed '/^\s*$/d'` | Deletes all 6 blank/whitespace/CRLF-blank lines (3 lines left) | Deletes all 6 blank/whitespace/CRLF-blank lines on Ubuntu (because Ubuntu BusyBox links glibc `regcomp`, which accepts `\s`) | Keeps spaces, tabs, and `^M$`; treats `\s` as literal `s` (deletes `"sss"`!) | **Not POSIX**: `\s` is a GNU extension; unsupported in BSD `sed` and non-glibc/musl BusyBox builds |
| `sed '/^$/d'` | Keeps spaces, tabs, and CRLF blanks (`^M$`, `  ^M$`); 8 lines left | Keeps spaces, tabs, and CRLF blanks (`^M$`, `  ^M$`); 8 lines left | Keeps spaces, tabs, and CRLF blanks (`^M$`, `  ^M$`); 8 lines left | Only deletes 0-length lines; `\r` is treated as a regular character, so `\r\n` is non-empty |
| `sed '/^[[:space:]]*$/d'` | Deletes all 6 blank/whitespace/CRLF-blank lines (3 lines left) | Deletes all 6 blank/whitespace/CRLF-blank lines (3 lines left) | Deletes all 6 blank/whitespace/CRLF-blank lines (3 lines left) | **POSIX-portable**: `[[:space:]]` matches space, `\t`, `\r`, `\v`, `\f` |

## Why `sed '/^[[:space:]]*$/d'` Also Removes CRLF Blank Lines

1. `sed` strips only `\n` (`0x0a`) when reading a line into the pattern space, leaving `\r` (`0x0d`, shown as `^M` in `cat -A`) in the line.
2. That is why `/^$/d` fails to remove a CRLF blank line (`\r\n`): the pattern space holds `\r`, which does not match `^$`.
3. In POSIX locales (`C` / UTF-8), the character class `[[:space:]]` matches horizontal and vertical whitespace including carriage return `\r` (`0x0d`), space (`0x20`), and tab (`0x09`). Therefore `/^[[:space:]]*$/d` matches both LF-only whitespace lines and CRLF blank/whitespace lines identically across GNU `sed`, BusyBox `sed`, and BSD/macOS `sed`.

## Verification

`bash work/R01-T052/check.sh` passed on Ubuntu 26.04.1 LTS (`sed (GNU sed) 4.9` and `BusyBox v1.37.0`), asserting byte-for-byte identical output between GNU `sed` and BusyBox `sed` for `/^[[:space:]]*$/d`.

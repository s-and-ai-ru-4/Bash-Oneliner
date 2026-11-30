# R01-T046 – `sed ':a;N;$!ba;s/\n//g'`

Tested on: Ubuntu 24.04, GNU bash 5.2.21, GNU sed / coreutils from Ubuntu 24.04.

## The parts
| Part | Meaning |
|---|---|
| `:a` | define a label called `a` |
| `N` | append a newline + the next input line to the pattern space |
| `$!ba` | if this is **not** (`!`) the last line (`$`), branch (`b`) to label `a` |
| `s/\n//g` | once the last line is in, delete every embedded newline |

sed then prints the pattern space and adds its usual single trailing `\n`.

## Pattern space for input `line1\nline2\nline3\n`
| Step | Command run | Pattern space after it |
|---|---|---|
| cycle start | read line 1 | `line1` |
| 1 | `N` (reads line 2) | `line1\nline2` |
| 2 | `$!ba` – not last line → jump to `:a` | `line1\nline2` |
| 3 | `N` (reads line 3) | `line1\nline2\nline3` |
| 4 | `$!ba` – last line → no jump | `line1\nline2\nline3` |
| 5 | `s/\n//g` | `line1line2line3` |
| end | auto-print | output `line1line2line3\n` |

## Alternatives and trailing newline (see check.sh)
| Command | Output | Final `\n`? |
|---|---|---|
| `sed ':a;N;$!ba;s/\n//g'` | `line1line2line3` | yes (sed re-adds it) |
| `sed -z 's/\n//g'` (GNU) | `line1line2line3` | no – the whole file is one NUL-terminated record, every `\n` removed |
| `tr -d '\n'` | `line1line2line3` | no |
| `paste -sd ''` | `line1line2line3` | yes |

## Memory on a 500 MB file (`/usr/bin/time -v`, 500 MB of 55-byte lines)
| Command | Max RSS | Wall time |
|---|---|---|
| `sed ':a;N;$!ba;s/\n//g'` | 1,067,992 KB (~1.0 GB) | 1.93 s |
| `sed -z 's/\n//g'` | 1,579,984 KB (~1.5 GB) | 1.82 s |
| `tr -d '\n'` | 1,772 KB | 0.42 s |
| `paste -sd ''` | 1,756 KB | 0.57 s |

Why the sed loop is heavy: `N` + `$!ba` keep appending until the last line, so the **entire file**
must sit in the pattern space before `s///` runs – memory grows with file size (here ~2× the file,
from buffer growth). `sed -z` is the same idea (one giant record). `tr` and `paste` stream the input
in small buffers, so memory stays constant (~1.7 MB) no matter how big the file is.

# Uppercasing: ranges, locales, and non-ASCII letters

## Why the slashes do not disappear

In `tr /a-z/ /A-Z/`, the first operand is the character set `/` plus the range `a-z`; the second is `/` plus `A-Z`. The slash in the first set maps to the slash in the second set, so it remains unchanged. For example, `printf '%s' 'a/b' | tr /a-z/ /A-Z/` produces `A/B`.

## Comparison procedure and environment

Ran `bash work/R01-T035/check.sh` in an Ubuntu 24.04 arm64 Docker container on an Apple Silicon Mac. The container used GNU coreutils `tr`, BusyBox `tr`, gawk, and Bash 5.2 with `LC_ALL=C.UTF-8`. The script verified that all five methods return the same result for ASCII input and printed each method's output for `straße café ÉCOLE`.

## Results

Fill this table from the output of `check.sh` in the required Linux environment before submitting the task:

| Method | Output for `straße café ÉCOLE` | Locale |
| --- | --- | --- |
| GNU `tr /a-z/ /A-Z/` | `STRAßE CAFé ÉCOLE` | `C.UTF-8` |
| BusyBox `tr /a-z/ /A-Z/` | `STRAßE CAFé ÉCOLE` | `C.UTF-8` |
| GNU `tr '[:lower:]' '[:upper:]'` | `STRAßE CAFé ÉCOLE` | `C.UTF-8` |
| `gawk` `toupper` | `STRAßE CAFÉ ÉCOLE` | `C.UTF-8` |
| Bash `${var^^}` | `STRAßE CAFÉ ÉCOLE` | `C.UTF-8` |

The slash check returned `A/B` for input `a/b`. All five methods returned `HELLO/WORLD ABC XYZ 123` for ASCII input. In this run, GNU and BusyBox `tr` left `é` lowercase, while gawk and Bash uppercased it to `É`; all methods left `ß` unchanged.

## Recommendation

For portable ASCII uppercasing, use the POSIX character classes: `tr '[:lower:]' '[:upper:]'`. Bash 4+ also provides `${var^^}`. This run shows that GNU and BusyBox `tr` and Bash/gawk can differ for non-ASCII letters, so do not assume every method performs the same Unicode case conversion.

# Removing the last line with `sed '$d'`

## Fixtures and check

The four input files cover a normal three-line file, a one-line file, an empty file, and a two-line file with no trailing newline. Each fixture has a corresponding expected output. Run `bash work/R01-T038/test.sh` to compare `sed '$d'` against those expected files.

## Results

The check passed on the host's macOS 27.2 arm64 system using BSD sed:

| Fixture | Result |
| --- | --- |
| Normal file | PASS |
| Single-line file | PASS |
| Empty file | PASS |
| No trailing newline | PASS; output is `first\n` |

The GitHub Actions workflow runs the same check on `ubuntu-latest` and `macos-latest`. Record the GNU sed result and any difference from BSD sed after the matrix completes.

## README alternative

The README says `sed '$d'` works with GNU and BSD sed and shows `awk 'NR>1 { print prev } { prev=$0 }'` as an alternative.

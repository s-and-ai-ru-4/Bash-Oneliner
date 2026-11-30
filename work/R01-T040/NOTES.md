# R01-T040: Usage and meaning of `NR` and `FNR` (`awk`)

## Environment Tested
- OS: macOS Darwin 27.2.0 (`arm64`)
- Shell: `zsh 5.9` / `GNU bash 3.2.57(1)-release`
- `awk`: `awk version 20200816` (BSD/one-true-awk)

## 1. Syntax Error in README Example as Written
Running the original command from `README.md` (missing the opening `{`):

```bash
awk 'print FILENAME, NR,FNR,$0}' fileA fileB
```

Output:
```text
awk: syntax error at source line 1
 context is
	 >>> print <<<  FILENAME, NR,FNR,$0}
	extra }
awk: bailing out at source line 1
EXIT: 2
```

Adding the missing `{` fixes the syntax error:
```bash
awk '{print FILENAME, NR, FNR, $0}' fileA fileB
```

## 2. Two-File Idiom (`NR==FNR`) on Two Rosters

Input files:
- `rosterA.txt`: `alice`, `bob`, `charlie`, `diana`
- `rosterB.txt`: `bob`, `diana`, `eve`, `frank`

### Join (lines of B whose `$1` appears in A)
```bash
awk 'NR==FNR{seen[$1]; next} $1 in seen' rosterA.txt rosterB.txt
```
Output:
```text
bob
diana
```

### Anti-join (lines of B whose `$1` does not appear in A)
```bash
awk 'NR==FNR{seen[$1]; next} !($1 in seen)' rosterA.txt rosterB.txt
```
Output:
```text
eve
frank
```

### Line-by-Line Explanation
1. `NR==FNR`: True only while `awk` is reading the **first** input file (`rosterA.txt`), because `NR` (total records read across all files) equals `FNR` (records read in the current file) only during the first file.
2. `{seen[$1]; next}`:
   - `seen[$1]` inserts the first field (`$1`) of the current line from file A as a key in the associative array `seen`.
   - `next` immediately skips the rest of the script and moves to the next input record, so the second pattern is never evaluated for file A.
3. `$1 in seen` (or `!($1 in seen)`):
   - Reached only for the **second** input file (`rosterB.txt`), where `NR > FNR`.
   - When the condition is true, `awk` executes its default action (`{print $0}`), printing the matching (or non-matching) line from file B.

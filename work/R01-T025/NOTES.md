# R01-T025 - Fix the Pass variable AWK entry

## Objective
Fix the shell quoting and assignment bugs in the README AWK command.

## Bug 1: Shell variable expansion
Double quotes allow Bash to expand $1 and $10 before AWK receives them.

Observed set -x output:

```text
+ awk -v a=bbo -v b=obb '==a && 0=b' work/R01-T025/fixture.txt
awk: cmd. line:1: ==a && 0=b
awk: cmd. line:1: ^ syntax error
```

Single quotes prevent premature shell expansion.

## Bug 2: Assignment instead of comparison
The expression $10=b assigns a value to column 10 instead of comparing it.

The assignment version returned three rows, including wrong1.

Using == correctly compares the values.

## Corrected command

```bash
awk -v a="$a" -v b="$b" '$1==a && $10==b' filename
```

## Observed output

```text
bbo 2 3 4 5 6 7 8 9 obb match1
bbo 2 3 4 5 6 7 8 9 obb match2
```

## Automated testing

Command: bats work/R01-T025/test.bats

Result: 3 tests, 0 failures.

## Conclusion
Single quotes preserve AWK field references.
The equality operator correctly filters matching rows.
Both bugs were reproduced and the corrected command passed all three tests.

## Test environment

Linux 6.8.0-1070-azure x86_64
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
GNU Awk 5.2.1, API 3.2, PMA Avon 8-g1, (GNU MPFR 4.2.1, GNU MP 6.3.0)

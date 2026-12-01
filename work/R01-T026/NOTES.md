# R01-T026 - Teach greedy regex matching

## Objective
Demonstrate greedy matching and teach safer regex patterns.

## Original command

sed 's/A-.*-e//g' filename

Input: "A-1-e x A-2-e"

The greedy pattern removes both tokens and the text between them.
The resulting line is empty.

## Improved command

sed 's/A-[^-]*-e//g' filename

Input: "A-1-e x A-2-e"
Output: " x "

The restricted character class prevents matching across hyphens.

## Practice exercises

Created six exercises with expected outputs in QUIZ.md.
Reference answers include restricted character classes,
numeric matching and an AWK implementation.

## Automated checker

The checker compares actual and expected outputs.
It returns exit code 0 when all exercises pass.
It returns a non-zero exit code when any exercise fails.

## Incorrect answer experiment

A deliberately greedy answer produced:
2 passed, 4 failed.
Exit code: 1.

This demonstrates that the checker rejects incorrect answers.

## README changes

Retained the original command.
Added an explanation of greedy matching.
Added the restricted regex alternative.

## Conclusion

Restricted character classes can prevent unintended
matches when processing multiple tokens on the same line.

## Test environment

Linux 6.8.0-1070-azure x86_64
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
sed (GNU sed) 4.9
GNU Awk 5.2.1, API 3.2, PMA Avon 8-g1, (GNU MPFR 4.2.1, GNU MP 6.3.0)

## Reference answer results

PASS: Exercise 1
PASS: Exercise 2
PASS: Exercise 3
PASS: Exercise 4
PASS: Exercise 5
PASS: Exercise 6
6 passed, 0 failed

## Incorrect answer results

FAIL: Exercise 1
Expected: < x >
Actual:   <>
FAIL: Exercise 2
Expected: < A-cat-e >
Actual:   <>
FAIL: Exercise 3
Expected: <X and X>
Actual:   <>
PASS: Exercise 4
PASS: Exercise 5
FAIL: Exercise 6
Expected: < A-ab-cd-e>
Actual:   <>
2 passed, 4 failed

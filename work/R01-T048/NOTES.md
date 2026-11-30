# R01-T048 – Property tests for `shuf -n`

Tested on: Ubuntu 24.04, GNU bash 5.2.21, GNU coreutils shuf, bats 1.10.
Run: `for i in $(seq 20); do bats work/R01-T048/test.bats || exit 1; done` → 20/20 passed.

Fixtures (`fixtures/`): `unique_1000.txt` (1,000 unique lines), `unique_50.txt` (50 unique),
`dups_1000.txt` (1,000 lines, only 100 distinct values, each 10×).

We can't test *which* lines come out, so we test properties that hold for every random run:

| Property | Why it must hold |
|---|---|
| exactly 100 lines from a 1,000-line file | `-n K` outputs `min(K, lines)` lines |
| all 50 lines from a 50-line file | shuf doesn't pad or repeat when K > input; it's a full permutation |
| every output line exists in the input | shuf only reorders/selects, never invents text |
| no repeats for unique input | default sampling is **without replacement** – each input line used at most once |
| output dups ≤ input dups | same reason, for a file that already has duplicates |
| `-r` repeats (`-n 2000` on 50 lines) | `-r` samples **with replacement**; 2000 > 50 forces a repeat (pigeonhole), so the test is deterministic |
| `--random-source=FILE` twice → identical | shuf's randomness comes only from that file's bytes, so same bytes = same output |

Note: every test is deterministic despite randomness – none depends on luck (e.g. the `-r` test
uses the pigeonhole principle rather than "probably repeats").

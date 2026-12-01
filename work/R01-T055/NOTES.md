# R01-T055: Testing GNU `sed`'s `first~step` Addresses and Portable `awk`

## Portability Note

`first~step` (e.g., `sed -n '0~3p'`) is a **GNU `sed` extension**. POSIX `sed` and BSD/macOS `sed` do not support `~` step addresses (BSD `sed` rejects `sed -n '0~3p'` as an invalid command/address syntax). For portable scripts across GNU, BSD/macOS, and BusyBox, use `awk 'NR%3==0'`.

## Prediction vs Actual for `2~0p`

- **Prediction (written before running):** With `first=2` and `step=0`, GNU `sed` either rejects `step=0` as an invalid address or matches `first + 0*k = 2` (printing only line `2`, since line numbers advance past `2` and `2 + 0*k` never matches lines `> 2`).
- **Actual output on `seq 10` with `sed (GNU sed) 4.9` (Ubuntu 26.04.1 LTS):**
  ```text
  $ seq 10 | sed -n '2~0p'
  2
  $ echo $?
  0
  ```
  GNU `sed` accepts `step=0` without error and prints only line `2`.

## Test Matrix (`seq 10` and Short File `seq 2`)

| GNU `sed` Address | Expected & Observed (`seq 10`) | Portable `awk` Equivalent | Short File (`seq 2`) |
|---|---|---|---|
| `0~3p` | `3`, `6`, `9` | `awk 'NR%3==0'` | *(empty)* |
| `1~3p` | `1`, `4`, `7`, `10` | `awk 'NR%3==1'` | `1` |
| `0~1p` | `1` … `10` (all lines) | `awk 'NR%1==0'` | `1`, `2` |
| `5~3p` | `5`, `8` | `awk 'NR>=5 && (NR-5)%3==0'` | *(empty)* |
| `2~0p` | `2` | `awk 'NR==2'` | `2` |

## Verification

`bats work/R01-T055/test.bats` runs all 12 tests (both GNU `sed` and portable `awk` cases, including `2~0p` and the `seq 2` file shorter than step `3`).

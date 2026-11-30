# R01-T058: Safe use of find -delete

## Disposable sandbox

The Bats setup creates six files in a fresh temporary directory:

| File | Size |
|---|---:|
| empty.mso | 0 bytes |
| ten.mso | 10 bytes |
| seventy_three.mso | 73 bytes |
| seventy_four.mso | 74 bytes |
| seventy_five.mso | 75 bytes |
| two_thousand.mso | 2000 bytes |

Always inspect the dry-run output before deleting, and include `-type f` so directories named `*.mso` are never matched:

```bash
find . -type f -name '*.mso' -size -74c -print
```

Expected matches: `empty.mso`, `ten.mso`, and `seventy_three.mso`. The order printed by find is not guaranteed.

## Size rounding

GNU find rounds file sizes up to the next unit when using `k`:

| Expression | Matches in this fixture |
|---|---|
| `-size -1k` | 0-byte file only |
| `-size -1024c` | 0, 10, 73, 74 and 75-byte files |

Use `c` when the threshold is intended to be an exact byte count. For files smaller than 74 bytes, use `-size -74c`.

## Option-order pitfall

Do not run this outside the disposable test directory:

```bash
find . -delete -name '*.mso'
```

Actions are evaluated as find traverses the tree. Since `-delete` occurs before the name test, it can delete every visited entry, not just `.mso` files. The Bats test demonstrates this only inside its own temporary fixture directory.

## Automated tests

Run on Linux with GNU find and Bats:

```bash
bats work/R01-T058/test.bats
```

The test suite checks the dry-run list, size rounding, the safe delete result, and the wrong-order behavior.
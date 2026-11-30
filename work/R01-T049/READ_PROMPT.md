# R01-T049 – `read -rsp $'Press any key to continue...\n' -n1 key`

Tested on: Ubuntu 24.04, GNU bash 5.2.21.

| Option | What it does | Demo |
|---|---|---|
| `-r` | raw: backslash is a normal character, not an escape | `printf 'a\\tb\n' \| { read -r x; echo "$x"; }` → `a\tb`; without `-r` → `atb` |
| `-s` | silent: typed characters are not echoed (useful for passwords / "any key") | `read -s -p 'pw: ' p; echo; echo "${#p} chars"` – nothing shown while typing |
| `-p TEXT` | print TEXT as a prompt (to stderr, only when input is a terminal) | `read -p 'Name: ' n` |
| `-n1` | return after **1** character, no Enter needed | `read -n1 k` returns as soon as you press a key |
| `$'…'` | ANSI-C quoting: `\n`, `\t`, … become real characters | `echo $'a\nb'` prints two lines; `'a\nb'` prints `a\nb` |
| `-t 5` | timeout: fail (exit >128) if nothing arrives in 5 s | `read -t 5 x \|\| echo timeout` |

So the one-liner prints "Press any key to continue..." + a newline, waits for exactly one key,
doesn't echo it, and stores it in `key`.

## Exercise: `ask_yn.sh`
Asks `Continue? [y/N]`; `y`/`Y` → exit 0, `n`/`N`/Enter → exit 1, any other key → asks again,
no key for 5 s → exit 1 (default No). Reference solution: `ask_yn.sh`.
Check: `bash work/R01-T049/check.sh work/R01-T049/ask_yn.sh` pipes `y`, `Y`, `n`, `N`, Enter,
`x` then `y`, and a silent pipe for the timeout; expects 0/0/1/1/1/0/1 – all pass.

## When stdin is not a terminal
- `-p` prompt is **not printed** (bash only shows it for a tty), so piped runs are silent.
- `-s` has no effect (there's no terminal echo to turn off).
- `-n1` reads one byte from the pipe; the rest stays for the next `read` – that's why `xy` works:
  first read gets `x` (ignored), second gets `y`.
- EOF (input ends) makes `read` fail immediately – we treat that as No, like a timeout.
- `-t 5` still works on pipes: an open pipe with no data times out after 5 s.

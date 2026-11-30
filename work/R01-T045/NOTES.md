# R01-T045 – `!!` and its modifiers

Tested on: Ubuntu 24.04, GNU bash 5.2.21 (interactive, `bash --norc -i`, recorded with `script` → `session.log`; commands in `input.txt`).

| Expansion | Meaning | Seen in session.log |
|---|---|---|
| `!!` | re-run the whole previous command | `echo alpha beta gamma` runs twice |
| `!!:p` | **print** the expansion, do not run it (it is added to history) | prints `echo alpha beta gamma`, no output line |
| `!!:s/a/b/` | previous command with first `a` replaced by `b` | `echo hello world` → `echo goodbye world` |
| `!!:0` | word 0 (the command name) | `echo !!:0` → `echo echo` |
| `!!:$` | last word | `echo !!:$` → `echo three` |

## histverify
With `shopt -s histverify`, a line containing a history expansion is not executed; the expanded
text is put back on the prompt. In the log, `sudo !!` produces a new prompt pre-filled with
`sudo whoami`, which only runs after pressing Enter again.

## A real risk of `sudo !!`
`!!` is "whatever ran last", not "what I think ran last". Example: you type
`rm -rf ./build/*` in the wrong directory, it fails with *Permission denied* on a few root-owned
files, and you reflexively type `sudo !!`. Bash immediately re-runs the destructive `rm -rf`
as root, in the wrong directory, with no chance to read it first. Worse, if another command
(e.g. a quick `ls`) was typed in between, `sudo !!` elevates a command you didn't intend.
Use `!!:p` to look first, or turn on `histverify` so the expanded command is always shown for review.

## Check
`bash work/R01-T045/check.sh` feeds an interactive bash `: touch FILE` then `!!:s/: //:p`;
it asserts `touch FILE` is printed and FILE does **not** exist, then that the README tip is present.

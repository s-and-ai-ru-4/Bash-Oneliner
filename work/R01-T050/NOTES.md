# R01-T050: Cross-Platform Check for Prefixing Every Line (`sed` vs `awk`)

## Environments Tested

| Platform | OS / Kernel | `sed` | `awk` | `bash` |
|---|---|---|---|---|
| GitHub Actions `ubuntu-latest` | Ubuntu 26.04.1 LTS (`7.0.0-1020-azure`) | `sed (GNU sed) 4.9` | `GNU Awk 5.3.2` | `5.3.9(1)-release` |
| GitHub Actions `macos-latest` | macOS (`Darwin 25.6.0 arm64`) | BSD `sed` | `awk version 20200816` (One True Awk) | `3.2.57(1)-release` |
| Local macOS | macOS (`Darwin 27.2.0 arm64`) | BSD `sed` | One True Awk | `3.2.57(1)-release` |

## Fixtures & Expected Behavior

| Fixture | Input bytes | `sed -e 's/^/bbo/'` | `awk '{print "bbo" $0}'` |
|---|---|---|---|
| `normal.txt` | `alpha\nbeta\ngamma\n` | `bboalpha\nbbobeta\nbbogamma\n` | `bboalpha\nbbobeta\nbbogamma\n` |
| `empty_lines.txt` | `first\n\nsecond\n\n` | `bbofirst\nbbo\nbbosecond\nbbo\n` | `bbofirst\nbbo\nbbosecond\nbbo\n` |
| `crlf.txt` | `one\r\ntwo\r\n\r\n` | `bboone\r\nbbotwo\r\nbbo\r\n` | `bboone\r\nbbotwo\r\nbbo\r\n` |
| `no_trailing_newline.txt` | `line1\nline2` | `bboline1\nbboline2` (preserves missing `\n`) | `bboline1\nbboline2\n` (`print` appends `ORS="\n"`) |

## CRLF Surprises (`cat -A` Output)

Running `sed -e 's/^/bbo/'` and `awk '{print "bbo" $0}'` on `work/R01-T050/fixtures/crlf.txt` on `ubuntu-latest` and inspecting with `cat -A` gives:

```text
cat -A (sed output):
bboone^M$
bbotwo^M$
bbo^M$
cat -A (awk output):
bboone^M$
bbotwo^M$
bbo^M$
```

### Why `^M$` appears and why it matters

1. **Both `sed` and `awk` use `\n` as the line delimiter by default.** The carriage return `\r` (`0x0d`, shown as `^M` by `cat -A`) is treated as an ordinary character at the end of the line content (`$0` in `awk`, pattern space in `sed`).
2. **Prefixing at `^` works cleanly, but `\r` stays at the end of every line.** When printed directly to a terminal, `\r` moves the cursor back to column 0 before `\n`, hiding itself visually. However, downstream tools see the trailing `\r` — for example, `grep 'one$'` fails to match `bboone\r`, and appending a suffix (`s/$/end/`) places `end` *after* `\r` (overwriting `bboone` visually in the terminal!).
3. **No trailing newline difference:** Both GNU `sed` and modern macOS BSD `sed` preserve the absence of a trailing `\n` on `no_trailing_newline.txt`, whereas `awk '{print "bbo" $0}'` always emits `ORS` (`\n`) at the end of the final line.
4. **macOS `cat` flag note:** GNU `cat` supports `cat -A` (equivalent to `-vET`); macOS BSD `cat` does not support `-A` and uses `cat -ev` instead.

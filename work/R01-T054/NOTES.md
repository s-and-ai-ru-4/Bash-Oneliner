# R01-T054: Comparing Four Ways to List Every File (`find`, `bash globstar`, `fdfind`, Python `os.walk`)

## Fixture Tree (`work/R01-T054/check.sh`)

Built dynamically in a temporary directory (`mktemp -d`) so 50,000 generated files are not committed to Git:

- `dir_00/file_0000.txt` … `dir_49/file_0999.txt`: **50,000** regular files
- `.hidden_root.txt` and `.hidden_dir/inside_hidden.txt`: **2** hidden regular files
- `symlink_to_file.txt` -> `dir_00/file_0000.txt` and `symlink_to_dir` -> `dir_00`: **2** symlinks
- `unreadable_dir/secret.txt` with `chmod 000 unreadable_dir`: **1** unreadable directory

## Correctness & Diff Comparison (Ubuntu 26.04.1 LTS)

All outputs were normalised with `sed 's|^\./||' | sort`:

| Tool / Command | Normalised Count | Diff vs `find . -type f` |
|---|---|---|
| `find . -type f` | `50,002` | Baseline (`50,000` regular + `2` hidden files) |
| `fdfind -t f -H .` | `50,002` | **No diff** (identical output to `find`) |
| `bash` (`shopt -s globstar dotglob nullglob; for p in **; do if [ -f "$p" ]; ...`) | `50,003` | `+symlink_to_file.txt` |
| `python3` (`os.walk('.')` + `os.path.isfile(p)`) | `50,003` | `+symlink_to_file.txt` |
| `find . -type f -not -path '*/.*'` | `50,000` | Excludes `.hidden_root.txt` and `.hidden_dir/inside_hidden.txt` |

### Explanation of Differences

1. **Hidden files:**
   - `find . -type f` and `os.walk('.')` include dotfiles and hidden directories by default.
   - `fdfind` skips hidden files by default; passing `-H` (`--hidden`) makes it match `find`.
   - Bash `globstar` skips dotfiles by default unless `shopt -s dotglob` is set.
   - `find . -type f -not -path '*/.*'` skips both hidden files (`.hidden_root.txt`) and anything under hidden directories (`.hidden_dir/inside_hidden.txt`), leaving the 50,000 non-hidden files.
2. **Symlinks:**
   - `find . -type f` and `fdfind -t f -H` inspect link types with `lstat` (`-L` not passed), so neither `symlink_to_file.txt` nor `symlink_to_dir` is listed or traversed.
   - In Bash, `[ -f "$p" ]` uses `stat` (following symlinks), so `symlink_to_file.txt` passes `[ -f ]` and appears in `globstar.txt`. Bash `**` (since Bash 4.3) does **not** follow `symlink_to_dir`.
   - In Python, `os.walk(".", followlinks=False)` places `symlink_to_dir` in `dirnames` without recursing into it, and places `symlink_to_file.txt` in `filenames`; `os.path.isfile(p)` follows symlinks and returns `True` unless `not os.path.islink(p)` is checked.
3. **Permission errors (`unreadable_dir`):**
   - `find` prints `find: './unreadable_dir': Permission denied` to `stderr` and exits with status `1` (while still printing all accessible files).
   - `bash` `globstar`, `fdfind -t f -H`, and `python3` `os.walk` (with default `onerror=None`) silently skip `unreadable_dir` and exit `0`.
4. **Ignore rules note:** In a directory with `.gitignore`, `fdfind` skips ignored files unless `-I` (`--no-ignore`) is also passed.

## `hyperfine` Benchmark (Ubuntu 26.04.1 LTS, 50,000+ file tree, 2 warmup + 5 runs)

| Command | Mean ± σ | Range (min … max) | Relative Speed |
|---|---|---|---|
| `find . -type f` | `21.6 ms ± 0.5 ms` | `21.1 ms … 22.4 ms` | `1.00×` (fastest) |
| `fdfind -t f -H .` | `23.6 ms ± 0.4 ms` | `23.4 ms … 24.3 ms` | `1.09 ± 0.03×` slower |
| `python3` (`os.walk` + `os.path.isfile`) | `180.8 ms ± 0.3 ms` | `180.3 ms … 181.0 ms` | `8.35 ± 0.21×` slower |
| `bash` (`globstar` + `dotglob` + `[ -f ]`) | `404.8 ms ± 2.2 ms` | `402.7 ms … 408.4 ms` | `18.70 ± 0.48×` slower |

Note: `find` and `fdfind` are both ~20 ms in C/Rust over a warm page cache; `bash`'s `for p in **; do [ -f "$p" ]; done` is slowest because it expands all 50k+ pathnames in memory, runs `[ -f ]` per entry, and invokes `printf` 50,000+ times.

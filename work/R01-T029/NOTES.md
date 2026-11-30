# R01-T029: Test What 'Count All Files' Really Counts

**Student:** Vishnu Kumawat (2601010389)  
**Task:** R01-T029 · 4 of 5  
**Repository:** `s-and-ai-ru-4/Bash-Oneliner`  
**Item:** `Count all files` — `ls | xargs -n1 wc -l` (README.md L1086)  

---

## 1. Problem Analysis

In the original `README.md` at line 1086, the entry was:
```bash
##### Count all files
```bash
ls |xargs -n1 wc -l
```
```

### Flaws in the Original Command:
1. **Wrong Metric (Line Count vs File Count):**
   `wc -l` prints the **newline count** of each file passed to it, rather than counting how many files exist. If a folder has 3 files with 2, 5, and 0 lines respectively, it prints `2`, `5`, and `0`, not `3`.
2. **Whitespace Splitting Bug:**
   `xargs` without `-d '\n'` or `-0` parses input using whitespace (spaces, tabs, newlines) as delimiters. A filename containing spaces, such as `'my notes.txt'`, is split into two separate arguments: `'my'` and `'notes.txt'`. `wc` attempts to read each individually and fails with `No such file or directory`.
3. **Directory Handling Error:**
   `ls` lists all directory entries (both files and subdirectories). When a directory name is passed to `wc -l`, it produces an error: `wc: <dirname>: read: Is a directory`.

---

## 2. Experimental Verification

### Fixture Directory Setup
A test fixture folder (`work/R01-T029/fixture`) was constructed containing:
- `file_2lines.txt`: 2 lines
- `file_5lines.txt`: 5 lines
- `file_empty.txt`: 0 lines (empty file)
- `my notes.txt`: 1 line (filename containing whitespace)
- `subdir/`: a sub-directory

### Running the Original README Command
```bash
$ cd work/R01-T029/fixture
$ ls | xargs -n1 wc -l
       2 file_2lines.txt
       5 file_5lines.txt
       0 file_empty.txt
wc: my: open: No such file or directory
wc: notes.txt: open: No such file or directory
wc: subdir: read: Is a directory
```

### Observations:
- Instead of returning a single integer count of files (`4`), it printed individual line counts for the files.
- It threw errors for `'my notes.txt'` because `xargs` broke it on the space.
- It threw an error on `subdir` because `wc` cannot count lines in a directory.

---

## 3. The Correct File Counter

To count all regular files in the current directory (non-recursive, ignoring directories and safely handling spaces):

```bash
find . -maxdepth 1 -type f | wc -l
```

### Output on Fixture:
```bash
$ find work/R01-T029/fixture -maxdepth 1 -type f | wc -l | tr -d ' '
4
```
It accurately returns `4` (the 4 regular files, correctly counting `'my notes.txt'` and excluding `subdir/`).

---

## 4. Repository & Heading Changes

1. **Rename Existing Heading:**
   - From: `##### Count all files`
   - To: `##### Count lines in each file`
   *(Accurately describes what `ls | xargs -n1 wc -l` actually does).*

2. **Add New Correct Entry:**
   ```markdown
   ##### Count all files in current directory
   ```bash
   find . -maxdepth 1 -type f | wc -l
   ```
   ```

---

## 5. Automated Tests
Implemented in `work/R01-T029/test.bats` and `work/R01-T029/check.sh`.
- Asserts that `ls | xargs -n1 wc -l` prints line counts (2, 5, 0).
- Captures failure on spaces (`my notes.txt`) and directory (`subdir`).
- Asserts `count_files.sh` and `find . -maxdepth 1 -type f | wc -l` return 4.
- Validates the updated `README.md` headings and commands.

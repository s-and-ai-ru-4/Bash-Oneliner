# R01-T032: What `sed -i` Really Does to Your Files

**Student:** Vishnu Kumawat (2601010389)  
**Task:** R01-T032 (1 of 5)  
**Repository:** `s-and-ai-ru-4/Bash-Oneliner`  
**Test Suite:** `bats work/R01-T032/test.bats`  

---

## 1. Executive Summary

The `sed -i` ("in-place") flag is widely used to modify files directly from the command line. However, `sed -i` does **not** edit files by modifying their disk blocks in-place. Instead, it performs an **out-of-place write and atomic rename**:
1. Creates a temporary file in the same directory (e.g., `sedXXXXXX`).
2. Reads the input file line-by-line and writes the transformed content to the temporary file.
3. Replaces the destination file with the temporary file using the `rename()` system call (or links original to a `.bak` backup first if specified).

This implementation has significant side effects:
- **Inode Replacement:** The file's inode changes upon modification, breaking existing hard links.
- **Symlink Destruction:** Running plain `sed -i` on a symlink silently deletes the symlink and replaces it with a detached regular file, leaving the original target file untouched. To modify the real target and preserve the link, GNU sed requires `--follow-symlinks`.
- **Platform Incompatibilities:** BSD / macOS `sed` requires an explicit argument for `-i` (e.g. `sed -i '' '...' f`), whereas GNU `sed` allows a bare `-i`.

---

## 2. Detailed Findings and Verifications

### 2.1 Backup Mechanism (`sed -i.bak`)

When invoked with an extension such as `sed -i.bak '/bbo/d' f`:
1. The original file `f` is renamed (or copied) to `f.bak`.
2. The newly created temporary file (without matching `bbo` lines) is renamed to `f`.

**Verification:**
```bash
$ cat f
apple
bbo line 1
banana
bbo line 2
cherry

$ cp f f.orig
$ sed -i.bak '/bbo/d' f

$ cmp f.orig f.bak
# Exit code 0 (byte-for-byte identical)

$ cat f
apple
banana
cherry
```
`f.bak` is 100% identical to the original file, while `f` has all lines containing `bbo` deleted.

---

### 2.2 Symbolic Links: Plain `-i` vs `--follow-symlinks`

#### Plain `sed -i` (Default GNU sed behavior):
When running `sed -i` on a symbolic link `link -> target`:
- GNU sed opens `link` for reading (following the symlink to read `target`).
- It writes output to a new temp file.
- It then calls `rename(tempfile, "link")`.
- Because `rename()` overwrites the directory entry `link`, the symlink is **destroyed** and replaced by a regular file! The original `target` file is never changed.

**Before:**
```
lrwxr-xr-x 1 user staff 11 Nov 30 15:02 symlink -> target_file
-rw-r--r-- 1 user staff 23 Nov 30 15:02 target_file
```

**After `sed -i 's/foo/bar/' symlink`:**
```
-rw-r--r-- 1 user staff 23 Nov 30 15:02 symlink
-rw-r--r-- 1 user staff 23 Nov 30 15:02 target_file
```
`symlink` is now a regular file, and `target_file` still contains the old content.

#### With `--follow-symlinks`:
GNU sed resolves the symlink to `target_file`, edits `target_file`, and leaves the symlink pointing to `target_file`:

```bash
$ sed -i --follow-symlinks 's/foo/bar/' symlink
```

**After:**
```
lrwxr-xr-x 1 user staff 11 Nov 30 15:02 symlink -> target_file
-rw-r--r-- 1 user staff 23 Nov 30 15:02 target_file (modified!)
```

---

### 2.3 Inode and Permissions (`stat`)

Because `sed -i` renames a new temporary file over the existing filename:
- The directory entry points to the temporary file's inode.
- Any hard link pointing to the original file will still point to the old inode with the unmodified data.

**Verification:**
```bash
$ stat -f "Inode: %i, Permissions: %Sp" f
Inode: 15705776, Permissions: -rw-r--r--

$ sed -i 's/apple/orange/' f

$ stat -f "Inode: %i, Permissions: %Sp" f
Inode: 15705777, Permissions: -rw-r--r--
```
Notice the inode changed from `15705776` to `15705777`.

---

### 2.4 Portability: GNU sed vs BSD / macOS sed

| Feature | GNU sed (Linux) | BSD sed (macOS) |
|---|---|---|
| In-place with backup | `sed -i.bak '...' f` | `sed -i.bak '...' f` |
| In-place without backup | `sed -i '...' f` | `sed -i '' '...' f` |
| Omitting backup extension | Works as expected | Fails (treats command as extension) |
| `--follow-symlinks` | Supported | Unsupported |

On macOS / BSD `sed`, executing `sed -i '/pattern/d' filename` results in:
```
sed: 1: "filename": invalid command code f
```
Because BSD `sed` interprets `'/pattern/d'` as the backup suffix and `filename` as the sed expression! To edit in-place without a backup on macOS, one must supply an empty string argument: `sed -i '' '/pattern/d' filename`.

---

## 3. Automated Test Suite

A Bats test suite is provided in `work/R01-T032/test.bats` covering:
1. `sed -i.bak` creates identical backup via `cmp` and removes targeted lines.
2. `sed -i` replaces symlink with regular file and leaves target untouched.
3. `sed -i --follow-symlinks` edits target in place and preserves symlink.
4. `sed -i` changes inode number.
5. macOS / BSD `sed -i ''` behavior.
6. `README.md` entry at L643 contains `-i.bak` and macOS note.

Run checks:
```bash
bats work/R01-T032/test.bats
# or
bash work/R01-T032/check.sh
```
All tests pass cleanly.

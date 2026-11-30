# R01-T057: Teach `comm` with class rosters

## Sample data

Both files are sorted alphabetically using the same locale.

**Class A — `classA.txt`**

```text
Ava
Ben
Chloe
Mia
Noah
```

**Class B — `classB.txt`**

```text
Ben
Ella
Mia
Owen
```

## Understanding the three columns

Run:

```bash
comm classA.txt classB.txt
```

The columns mean:

1. First column: names found only in Class A.
2. Second column: names found only in Class B.
3. Third column: names found in both classes.

The output is tab-separated. A line in the third column is indented by two tabs; a line in the second column is indented by one tab.

Use these options to hide a column:

- `comm -1 classA.txt classB.txt`: hide column 1 (Class A only).
- `comm -2 classA.txt classB.txt`: hide column 2 (Class B only).
- `comm -3 classA.txt classB.txt`: hide column 3 (common names).

## Why sorting matters

`comm` expects both inputs to be sorted in the same locale. With an unsorted first file, GNU `comm` prints:

```text
comm: file 1 is not in sorted order
```

Fix both files before comparing them:

```bash
LC_ALL=C sort -u classA.txt -o classA.txt
LC_ALL=C sort -u classB.txt -o classB.txt
```

The `-u` option sorts the lines and removes duplicates. Setting `LC_ALL=C` makes the sort order consistent for both files and the later comparison.

## Practice questions

1. Which names are present in both classes?
2. Which names appear only in Class A?
3. Which names appear only in Class B?
4. Which names appear in exactly one of the two classes?
5. How many names are present in both classes?

## Reference answers

1. **Both classes:** `Ben`, `Mia`
   - Command: `comm -12 classA.txt classB.txt`
   - Expected output:
     ```text
     Ben
     Mia
     ```

2. **Only Class A:** `Ava`, `Chloe`, `Noah`
   - Command: `comm -23 classA.txt classB.txt`
   - Expected output:
     ```text
     Ava
     Chloe
     Noah
     ```

3. **Only Class B:** `Ella`, `Owen`
   - Command: `comm -13 classA.txt classB.txt`
   - Expected output:
     ```text
     Ella
     Owen
     ```

4. **Exactly one class:** `Ava`, `Chloe`, `Ella`, `Noah`, `Owen`
   - Command: `comm -3 classA.txt classB.txt`
   - Expected output (Class B-only names are indented by one tab):
     ```text
     Ava
     Chloe
     	Ella
     Noah
     	Owen
     ```

5. **Number present in both:** `2`
   - Command: `comm -12 classA.txt classB.txt | wc -l`
   - Expected output:
     ```text
     2
     ```

## Automated check

Run from the repository root:

```bash
bash work/R01-T057/check.sh
```

The script checks all three output columns, the three suppression options, the five reference answers, the unsorted-input warning, and the `sort -u` correction.

# `NR` and `FNR` Output Annotation

## Command
```bash
awk '{print FILENAME, NR, FNR, $0}' fileA fileB
```

## Inputs
- `fileA`:
  ```text
  a
  b
  c
  ```
- `fileB`:
  ```text
  d
  e
  ```

## Output
```text
fileA 1 1 a
fileA 2 2 b
fileA 3 3 c
fileB 4 1 d
fileB 5 2 e
```

## Column-by-Column Annotation

| Column | `awk` Variable | Meaning | Observed Values |
| --- | --- | --- | --- |
| 1 | `FILENAME` | Name of the input file currently being processed. | `fileA` for the first 3 lines, then `fileB` for the next 2 lines. |
| 2 | `NR` | **Number of Records**: cumulative record (line) counter across **all** input files. | `1`, `2`, `3`, `4`, `5` (continues incrementing across file boundaries). |
| 3 | `FNR` | **File Number of Records**: record (line) counter within the **current** input file. | `1`, `2`, `3` for `fileA`, then resets to `1`, `2` for `fileB`. |
| 4 | `$0` | The entire current input record (line). | `a`, `b`, `c`, `d`, `e`. |

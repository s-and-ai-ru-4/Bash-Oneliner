# Measuring parallel `xargs`

## Benchmark setup

Ran `bash work/R01-T036/benchmark.sh` in an Ubuntu 24.04.5 arm64 Docker container with hyperfine 1.18.0, GNU `xargs`, `nproc`, and gzip. The sleep comparison uses five one-second jobs so the expected wall time is about one second with `-P 5` and about five seconds without parallelism. This avoids the old example's confusing `echo {1..5}` input, which gives `sleep` durations 1, 2, 3, 4, and 5 seconds.

The CPU benchmark creates a 50,000,000-byte random source file, copies it to eight inputs, then compresses those same eight files with `gzip -kf` at `-P 1`, `2`, `4`, and `$(nproc)`. It records three runs and reports the median. `nproc` in the container reflects the CPU count available to it; include that value when recording results. The jobs compress independent files, so no shared output file is written.

## Results

The hyperfine sleep results are means across five runs. Compression results are medians across three runs.

| Benchmark | Measured time |
| --- | ---: |
| Sleep, parallel (`-P 5`) | 1.005 s (± 0.001 s) |
| Sleep, serial (`-n 1`) | 5.027 s (± 0.005 s) |
| Compression (`-P 1`) | 11.402 s |
| Compression (`-P 2`) | 5.637 s |
| Compression (`-P 4`) | 2.818 s |
| Compression (`-P $(nproc)`, 10) | 1.420 s |
| `nproc` value | 10 |

Compression time roughly halved as parallelism doubled through the effective eight workers, so this run did not show CPU or storage saturation before that point. There are only eight input files; even with `nproc=10`, at most eight gzip jobs can run at once. More workers cannot improve this workload beyond eight active jobs. This is a job-count ceiling, not evidence that the CPU or storage itself reached a throughput plateau.

`bash work/R01-T036/check.sh` also passed on macOS; it measured the five-job parallel sleep at 1.020 s, below its 2 s limit.

## Interleaved output

Parallel jobs write to the same terminal in whichever order they run. For example, this deliberately splits each job's line into separate writes, so output can interleave:

```bash
seq 1 8 | xargs -n 1 -P 4 sh -c 'printf "job %s: " "$1"; sleep 0.1; printf "done\n"' _
```

One simple fix is to have each job write to its own file, then read those files after all jobs finish:

```bash
outdir=$(mktemp -d)
seq 1 8 | xargs -n 1 -P 4 sh -c \
  '{ printf "job %s: " "$1"; sleep 0.1; printf "done\n"; } > "$0/$1.log"' \
  "$outdir"
cat "$outdir"/*.log
```

## README wording

The README shows five equal one-second jobs for a meaningful `-P 5` versus serial comparison. Its compression example includes the measured `P=10` median and the tested platform/input details.

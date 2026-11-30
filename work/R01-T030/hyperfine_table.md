| Command | Mean Wall Time [ms] | Change | Factor |
|:---|---:|---:|:---|
| `/bin/bash` | 1.0 ± 0.7 |  |  |
| `users` | 0.6 ± 0.1 | -36.5% | (1.6x faster) |
| `who \| awk '{print $1}' \| sort -u` | 2.1 ± 0.2 | +109.3% | (2.1x slower) |

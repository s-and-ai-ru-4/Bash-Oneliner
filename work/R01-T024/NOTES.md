# R01-T024 - Handle download failures with wget -O

## Objective
Investigate failed downloads and implement a safer download script.

## Experiment 1: Successful wget download

URL: LICENSE file from the Bash-Oneliner repository.

Observed results:
- Exit code: 0
- File size: 1065 bytes
- Download successful.

## Experiment 2: Failed wget download

URL: does-not-exist

Observed results:
- HTTP response: 404 Not Found
- Exit code: 8 (server error response)
- File size: 0 bytes

The wget -O command left an empty output file after failure.

## Solution: fetch.sh

The script downloads into a temporary file.
Only a successful download is moved to the destination.
Failed downloads return a non-zero exit code.
The EXIT trap removes the temporary file.

## Safe download results

Successful download:
- Exit code: 0
- File size: 1065 bytes
- Downloaded content matches the original file.

Failed download:
- Exit code: 8
- No incomplete destination file was created.

## README changes

Added a warning about empty or partial files after wget failures.
Added curl -fsSL -o as an alternative for handling HTTP errors.
The curl download produced a 1065-byte file.

## Conclusion

Downloading to a temporary file prevents incomplete downloads
from replacing the final destination file.

## Test environment

Linux 6.8.0-1070-azure x86_64
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
GNU Wget 1.21.4 built on linux-gnu.
curl 8.5.0 (x86_64-pc-linux-gnu) libcurl/8.5.0 OpenSSL/3.0.13 zlib/1.3 brotli/1.1.0 zstd/1.5.5 libidn2/2.3.7 libpsl/0.21.2 (+libidn2/2.3.7) libssh/0.10.6/openssl/zlib nghttp2/1.59.0 librtmp/2.3 OpenLDAP/2.6.10

## Automated validation

ShellCheck: PASS

1..4
ok 1 Valid URL creates a non-empty file
ok 2 Invalid URL fails without leaving an output file
ok 3 Failed download preserves an existing file
ok 4 Failed download removes temporary files

# Reliable conditional downloads

## Original example

Ran `bash work/R01-T037/live-check.sh` in Ubuntu 24.04.5 arm64 with curl 8.5.0 and wget 1.21.4. It executes the README's original `http://www.example.net/file.txt` example, records its output and exit status, downloads the current upstream LICENSE, and records both validator requests and the SHA-256.

The original URL returned `404 Not Found`; `wget` exited with status 8.

## Local automated tests

`bats work/R01-T037/test.bats` passed all four tests in Ubuntu 24.04.5. It uses a local Python HTTP server so the tests are repeatable and do not depend on GitHub availability. It covers the first download, a second request returning HTTP 304 with an unchanged timestamp and checksum, a `curl -z` request with `If-Modified-Since`, and a bad URL that leaves the existing destination intact without a partial file. The fixture's SHA-256 is compared with the expected digest computed from its known contents.

## Live results

Live evidence is saved in `live-results.txt`.

| Check | Result |
| --- | --- |
| Original example.net URL | HTTP 404; `wget` exit status 8 |
| First LICENSE request | HTTP 200; 1,065 bytes downloaded |
| SHA-256 | `2d4924a0bc53af5dd1d7be35b8f2a0d5718781803576caccab180e35ae083f98` |
| Second request using `curl -z` | Sent `If-Modified-Since`; HTTP 200 because the response had no `Last-Modified` header, so it downloaded the body again |
| Second request using saved ETag | Sent `If-None-Match`; HTTP 304 and no response body |
| SHA-256 after conditional requests | Unchanged |

## Implementation notes

The helper quotes paths and URLs, retries transient failures, downloads to a temporary file, and only replaces the destination after a successful response. It prefers ETag comparison when the server supplies an ETag, and falls back to `curl -z` when only a Last-Modified date is available. An HTTP 304 discards the temporary file and preserves the existing destination. The LICENSE endpoint returned an ETag but no Last-Modified header, so `curl -z` alone did not avoid the repeat transfer; the ETag validator did. The README shows the requested direct `curl -fsSL --retry 2 -z "$data" -o "$data" "$url"` alternative and its server requirement.

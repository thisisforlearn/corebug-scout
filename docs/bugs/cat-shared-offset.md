# Bug 1: `cat` data loss with shared stdout file offset

- **Tool:** `cat`
- **Affected baseline:** GNU coreutils `v9.13` (and observed on 9.13 builds)
- **Fixed by (upstream):** `36ebb9cb87` ("cat: fix data loss with shared file offsets")
- **Upstream report:** https://github.com/coreutils/coreutils/issues/573
- **Repro script:** [`repro/cat-shared-offset.sh`](../../repro/cat-shared-offset.sh)
- **Patch (v9.13):** [`patches/0001-cat-shared-offset.patch`](../../patches/0001-cat-shared-offset.patch)

## Summary

When `cat` reads from a pipe and writes to a regular file on stdout while another process is also writing to that same file (shared file offset), `cat` can trigger a Linux `splice()` path that races on the shared offset. This can overwrite bytes and produce truncated/corrupted output.

## Why it happens

In v9.13, `cat` may choose `splice_cat()` for pipe input. On Linux, `splice()` interacting with a regular-file stdout that shares its file offset with another writer is unsafe in this scenario. The fix avoids `splice()` when stdout is a regular file and input is a pipe/FIFO/socket not controlled by `cat`.

## Reproducer (concept)

```sh
# expected: 16000 bytes
{ for i in $(seq 2000); do echo out; echo err >&2; done | cat; } >log 2>&1
wc -c log
```

Buggy builds can produce less than 16000 bytes (lost/overwritten data). Fixed builds keep the full 16000 bytes.

## What our check proves

- `--expect buggy` passes only if data loss is observed on the v9.13 build.
- `--expect fixed` passes only if all runs produce the correct size after applying the patch.
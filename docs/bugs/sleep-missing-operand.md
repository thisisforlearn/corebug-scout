# Bug 2: `sleep --` missing-operand diagnostic

- **Tool:** `sleep`
- **Affected baseline:** GNU coreutils `v9.13`
- **Fixed by (upstream):** `be28f8572d` ("sleep: diagnose a missing operand with just --")
- **Repro script:** [`repro/sleep-missing-operand.sh`](../../repro/sleep-missing-operand.sh)
- **Patch (v9.13):** [`patches/0002-sleep-missing-operand.patch`](../../patches/0002-sleep-missing-operand.patch)

## Summary

`sleep --` should be treated as an option delimiter followed by no operands, which means a missing operand error. In v9.13, the check used `argc == 1` and missed the case where `--` was consumed by option parsing, so `sleep --` exited successfully with no diagnostic.

## Why it happens

`getopt_long` consumes `--` and advances `optind`. v9.13 checked only `argc == 1`, not `argc <= optind`. The fix checks `argc <= optind`.

## Reproducer

```sh
sleep --
echo $?
```

- Buggy (v9.13): exit code `0`, no missing-operand error.
- Fixed: nonzero exit and a `missing operand` diagnostic.

## What our check proves

- `--expect buggy` passes only when `sleep --` exits `0`.
- `--expect fixed` passes only when `sleep --` exits nonzero and prints `missing operand`.
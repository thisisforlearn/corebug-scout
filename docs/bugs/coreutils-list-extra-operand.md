# Bug 3: `coreutils --list` accepts an extra operand

- **Tool:** `coreutils` (multicall binary)
- **Affected baseline:** GNU coreutils `v9.13`
- **Fixed by (upstream):** `fe71ff3d6f` ("all: reject extra operands with --list")
- **Upstream report/PR:** https://github.com/coreutils/coreutils/issues/549 / https://github.com/coreutils/coreutils/pull/570
- **Repro script:** [`repro/coreutils-list-extra-operand.sh`](../../repro/coreutils-list-extra-operand.sh)
- **Patch (v9.13):** [`patches/0003-coreutils-list-extra-operand.patch`](../../patches/0003-coreutils-list-extra-operand.patch)

## Summary

The multicall `coreutils` binary supports `--list` to print supported program names. In v9.13, it does not reject extra operands, so `coreutils --list extra_operand` incorrectly succeeds and prints the list.

## Why it happens

After option parsing, v9.13 goes straight to handling `--list` and exits success without checking whether extra operands remain (`optind != argc`).

## Reproducer

```sh
coreutils --list extra_operand
echo $?
```

- Buggy (v9.13): exit code `0`, prints program list.
- Fixed: nonzero exit (usage/error), extra operand rejected.

## What our check proves

- `--expect buggy` passes only when the extra operand is accepted (exit `0` and list printed).
- `--expect fixed` passes only when the extra operand is rejected (nonzero exit).
#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 --expect buggy|fixed --bin <coreutils-src-dir>" >&2
  exit 2
}

EXPECT=""
BIN=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --expect) EXPECT="${2:-}"; shift 2 ;;
    --bin) BIN="${2:-}"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "unknown arg: $1" >&2; usage ;;
  esac
done

[[ "$EXPECT" == "buggy" || "$EXPECT" == "fixed" ]] || usage
[[ -n "$BIN" ]] || usage

CU_BIN="$BIN/coreutils"
[[ -x "$CU_BIN" ]] || { echo "ERROR: missing executable: $CU_BIN (build with --enable-single-binary=symlinks)" >&2; exit 2; }

set +e
out=$("$CU_BIN" --list extra_operand 2>&1)
rc=$?
set -e

echo "command: coreutils --list extra_operand"
echo "exit_code: $rc"
echo "output (first 10 lines):"
printf '%s\n' "$out" | sed -n '1,10p'

if [[ "$EXPECT" == "buggy" ]]; then
  # Bug: v9.13 accepts extra operand with --list and still lists programs (exit 0).
  if [[ "$rc" -eq 0 ]] && printf '%s\n' "$out" | grep -q "coreutils"; then
    echo "PASS: bug confirmed (extra operand was accepted, --list still succeeded)"
    exit 0
  fi
  echo "FAIL: expected buggy behavior (exit 0 with program list), got exit $rc" >&2
  exit 1
else
  # Fixed: extra operand must be rejected.
  if [[ "$rc" -ne 0 ]]; then
    echo "PASS: fixed behavior confirmed (extra operand rejected)"
    exit 0
  fi
  echo "FAIL: expected nonzero exit for extra operand, got exit 0" >&2
  exit 1
fi
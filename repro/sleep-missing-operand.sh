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

SLEEP_BIN="$BIN/sleep"
[[ -x "$SLEEP_BIN" ]] || { echo "ERROR: missing executable: $SLEEP_BIN" >&2; exit 2; }

set +e
out=$("$SLEEP_BIN" -- 2>&1)
rc=$?
set -e

echo "command: sleep --"
echo "exit_code: $rc"
echo "output:"
printf '%s\n' "$out"

if [[ "$EXPECT" == "buggy" ]]; then
  # Bug: v9.13 treats `sleep --` as if no operand-check triggered and exits 0 silently.
  if [[ "$rc" -eq 0 ]]; then
    echo "PASS: bug confirmed (sleep -- exited 0 with missing operand undiagnosed)"
    exit 0
  fi
  echo "FAIL: expected buggy behavior (exit 0), got exit $rc" >&2
  exit 1
else
  # Fixed: should diagnose missing operand and exit nonzero.
  if [[ "$rc" -ne 0 ]] && printf '%s\n' "$out" | grep -qi "missing operand"; then
    echo "PASS: fixed behavior confirmed (missing operand diagnosed)"
    exit 0
  fi
  echo "FAIL: expected missing-operand diagnostic with nonzero exit" >&2
  exit 1
fi
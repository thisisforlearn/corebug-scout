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

CAT_BIN="$BIN/cat"
[[ -x "$CAT_BIN" ]] || { echo "ERROR: missing executable: $CAT_BIN" >&2; exit 2; }

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

# Reproducer based on coreutils/coreutils#573 (reported by oech3, original case by SichenLiang).
# When cat reads from a pipe and stdout is a regular file whose file offset is shared
# with another writer, splice() can corrupt the shared offset and bytes get overwritten.
# Expected size: 2000 * ("out\n" + "err\n") = 2000 * 8 = 16000 bytes.
runs=20
bad=0
good=0
for i in $(seq 1 "$runs"); do
  log="$TMPDIR/log.$i"
  { for j in $(seq 2000); do echo out; echo err >&2; done | "$CAT_BIN"; } >"$log" 2>&1 || true
  size=$(wc -c < "$log")
  if [[ "$size" -ne 16000 ]]; then
    bad=$((bad+1))
  else
    good=$((good+1))
  fi
  printf 'run %02d/%d: size=%s\n' "$i" "$runs" "$size"
done

echo "summary: good=$good bad=$bad expected_size=16000 runs=$runs"

if [[ "$EXPECT" == "buggy" ]]; then
  if [[ "$bad" -gt 0 ]]; then
    echo "PASS: bug confirmed (shared-offset data loss observed on buggy build)"
    exit 0
  fi
  echo "FAIL: expected to observe bug on buggy build, but all runs were correct" >&2
  exit 1
else
  if [[ "$bad" -eq 0 ]]; then
    echo "PASS: fixed behavior confirmed (no data loss across $runs runs)"
    exit 0
  fi
  echo "FAIL: observed data loss on fixed build ($bad/$runs runs wrong)" >&2
  exit 1
fi
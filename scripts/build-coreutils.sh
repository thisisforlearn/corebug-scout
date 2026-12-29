#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: build-coreutils.sh --version v9.13 --out <dir> [--apply-patches] [--jobs N]

Builds GNU coreutils from the official release tarball.
--apply-patches applies patches from ./patches/*.patch in order.
EOF
  exit 2
}

VERSION=""
OUT=""
APPLY=0
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 2)}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;
    --apply-patches) APPLY=1; shift ;;
    --jobs) JOBS="${2:-}"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "unknown arg: $1" >&2; usage ;;
  esac
done

[[ -n "$VERSION" && -n "$OUT" ]] || usage

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$(mkdir -p "$OUT" && cd "$OUT" && pwd)"
WORK="$OUT/_work"
mkdir -p "$WORK"

ver_num="${VERSION#v}"
TARBALL="coreutils-${ver_num}.tar.xz"
URL="https://ftp.gnu.org/gnu/coreutils/${TARBALL}"

echo "[build] version=$VERSION out=$OUT apply_patches=$APPLY jobs=$JOBS"
echo "[build] downloading $URL"
if [[ ! -f "$WORK/$TARBALL" ]]; then
  curl -fL --retry 3 --retry-delay 2 -o "$WORK/$TARBALL.part" "$URL"
  mv "$WORK/$TARBALL.part" "$WORK/$TARBALL"
else
  echo "[build] tarball cached: $WORK/$TARBALL"
fi

SRC="$WORK/coreutils-${ver_num}"
if [[ -d "$SRC" && "$APPLY" -eq 1 && ! -f "$SRC/.patches-applied" ]]; then
  echo "[build] clean re-extract for patch application..."
  rm -rf "$SRC"
fi
if [[ ! -d "$SRC" ]]; then
  echo "[build] extracting..."
  tar -C "$WORK" -xf "$WORK/$TARBALL"
fi

if [[ "$APPLY" -eq 1 && ! -f "$SRC/.patches-applied" ]]; then
  echo "[build] applying patches..."
  for p in "$ROOT"/patches/*.patch; do
    echo "[build]  -> $(basename "$p")"
    if patch -d "$SRC" -p1 --dry-run < "$p" >/dev/null 2>&1; then
      patch -d "$SRC" -p1 < "$p"
    else
      echo "[build] ERROR: patch failed to apply: $p" >&2
      echo "[build] showing patch attempt:" >&2
      patch -d "$SRC" -p1 --dry-run < "$p" || true
      exit 1
    fi
  done
  # sanity checks: make sure patched source is present
  grep -q "argc <= optind" "$SRC/src/sleep.c" || { echo "[build] ERROR: sleep patch not present in source" >&2; exit 1; }
  grep -q "if (optind != argc)" "$SRC/src/coreutils.c" || { echo "[build] ERROR: coreutils patch not present in source" >&2; exit 1; }
  grep -q "Avoid it for regular files on standard output" "$SRC/src/cat.c" || { echo "[build] ERROR: cat patch not present in source" >&2; exit 1; }
  echo "[build] patch sanity checks passed"
  touch "$SRC/.patches-applied"
  echo "[build] patches applied OK"
elif [[ "$APPLY" -eq 1 ]]; then
  echo "[build] patches already applied"
fi

BUILD="$OUT/build"
mkdir -p "$BUILD"
cd "$BUILD"

if [[ ! -f Makefile ]]; then
  echo "[build] configuring..."
  # --enable-single-binary=symlinks gives us the multicall `coreutils` binary
  # and also individual program names as symlinks.
  "$SRC/configure" --quiet --enable-single-binary=symlinks
else
  echo "[build] configure already done (Makefile exists)"
fi

echo "[build] compiling (this may take a while)..."
make -j"$JOBS" --no-print-directory

# Expose a stable ./src path in OUT for repro scripts
ln -sfn "$BUILD/src" "$OUT/src"

echo "[build] done. binaries at: $OUT/src"
ls -la "$OUT/src/coreutils" "$OUT/src/cat" "$OUT/src/sleep" 2>/dev/null || true
#!/usr/bin/env bash
set -euo pipefail

# Builds docs/taquin.wasm directly from the formally verified `al` source files.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

AL="${AL_BIN:-$(command -v al || echo "$HOME/Developer/al/.build/out/Products/Debug/al")}"
if [ ! -x "$AL" ]; then
    AL="$HOME/.local/bin/al"
fi
LLVM_PREFIX="${LLVM_PREFIX:-/opt/homebrew/opt/llvm@23}"
if [ ! -d "$LLVM_PREFIX/bin" ]; then
    LLVM_PREFIX="/opt/homebrew/opt/llvm"
fi

CLANG="${CLANG:-$LLVM_PREFIX/bin/clang}"
LLVM_LINK="${LLVM_LINK:-$LLVM_PREFIX/bin/llvm-link}"
OPT="${OPT:-$LLVM_PREFIX/bin/opt}"
WASMLD="${WASMLD:-$(command -v wasm-ld || echo "$HOME/.swiftly/bin/wasm-ld")}"

echo "=== 1. Format, Lint & FormalSAT Verify al sources ==="
"$AL" format --check "$ROOT/wasm/"
"$AL" lint "$ROOT/wasm/taquin_board.al"
"$AL" lint "$ROOT/wasm/taquin_solver.al"
"$AL" lint "$ROOT/wasm/taquin_any.al"
"$AL" lint "$ROOT/wasm/taquin_constructive.al"
"$AL" lint "$ROOT/wasm/taquin_wd.al"
"$AL" verify "$ROOT/wasm/taquin_board.al" >/dev/null
"$AL" test "$ROOT/wasm/taquin_board.al" >/dev/null
echo "FormalSAT verify & native tests: taquin_board.al proven"

echo "=== 2. Emit Lane-2 LLVM IR from al ==="
"$AL" build "$ROOT/wasm/taquin_board.al" --target llvm -o "$TMP/board.ll" >/dev/null
"$AL" build "$ROOT/wasm/taquin_solver.al" --target llvm -o "$TMP/solver.ll" >/dev/null
"$AL" build "$ROOT/wasm/taquin_any.al" --target llvm -o "$TMP/any.ll" >/dev/null
"$AL" build "$ROOT/wasm/taquin_constructive.al" --target llvm -o "$TMP/constructive.ll" >/dev/null
"$AL" build "$ROOT/wasm/taquin_wd.al" --target llvm -o "$TMP/wd.ll" >/dev/null
sed -e '/^target datalayout/d' -e 's/^define linkonce_odr /define /' "$TMP/board.ll" > "$TMP/board_w32.ll"
sed '/^target datalayout/d' "$TMP/solver.ll" > "$TMP/solver_w32.ll"
sed '/^target datalayout/d' "$TMP/any.ll" > "$TMP/any_w32.ll"
sed '/^target datalayout/d' "$TMP/constructive.ll" > "$TMP/constructive_w32.ll"
sed '/^target datalayout/d' "$TMP/wd.ll" > "$TMP/wd_w32.ll"

echo "=== 3. Link, optimize (-O3 wasm32) & emit docs/taquin.wasm ==="
"$LLVM_LINK" "$TMP/board_w32.ll" "$TMP/solver_w32.ll" "$TMP/any_w32.ll" "$TMP/constructive_w32.ll" "$TMP/wd_w32.ll" -o "$TMP/merged.bc"
"$OPT" -mtriple=wasm32-unknown-unknown -O3 "$TMP/merged.bc" -o "$TMP/opt.bc"
"$CLANG" --target=wasm32-unknown-unknown -O3 -c "$TMP/opt.bc" -o "$TMP/taquin.o"

# --stack-first places the 64 KiB call stack in page 0 [0..65536).
# 24 pages (1.5 MiB) linear memory holds scratch buffers + full 24,964-state Walking Distance tables!
"$WASMLD" --no-entry --stack-first --initial-memory=1572864 --gc-sections --strip-all \
    --export=generate_3x3 \
    --export=generate_4x4 \
    --export=generate_4x4_fast \
    --export=solve_3x3 \
    --export=solve_4x4 \
    --export=solve_4x4_wd \
    --export=wd_init \
    --export=taquin3_verify \
    --export=taquin4_verify \
    --export=Taquin__Width3__manhattan \
    --export=Taquin__Width4__manhattan \
    --export=Taquin__Width3__inversions \
    --export=Taquin__Width4__inversions \
    --export=Taquin__Width3__is_solvable \
    --export=Taquin__Width4__is_solvable \
    --export=any_manhattan \
    --export=any_disorder \
    --export=any_inversions \
    --export=any_is_solvable \
    --export=any_generate \
    --export=any_solve_constructive \
    --export-memory \
    "$TMP/taquin.o" -o "$ROOT/docs/taquin.wasm"

ls -lh "$ROOT/docs/taquin.wasm"

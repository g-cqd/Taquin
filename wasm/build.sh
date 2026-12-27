#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
AL_BIN="${AL_BIN:-$HOME/.local/bin/al}"
if [ ! -x "$AL_BIN" ]; then
  AL_BIN="$ROOT_DIR/../../al/build/al"
fi
WASM_LD="${WASM_LD:-$(command -v wasm-ld || echo "$HOME/.swiftly/bin/wasm-ld")}"

if [ ! -x "$AL_BIN" ]; then
  echo "error: pure-al compiler binary not found at $AL_BIN" >&2
  exit 1
fi
if [ ! -x "$WASM_LD" ]; then
  echo "error: wasm-ld not found (install llvm/lld or set WASM_LD)" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

FILES=(
  "$ROOT_DIR/wasm/taquin_board.al"
  "$ROOT_DIR/wasm/taquin_solver.al"
  "$ROOT_DIR/wasm/taquin_any.al"
  "$ROOT_DIR/wasm/taquin_constructive.al"
  "$ROOT_DIR/wasm/taquin_wd.al"
)

echo "==> [1/4] Formatting & strict lint checks (0 violations)..."
"$AL_BIN" format --check "${FILES[@]}"
"$AL_BIN" lint "${FILES[@]}"

echo "==> [2/4] Type-checking & FormalSAT proof verification..."
"$AL_BIN" verify "${FILES[@]}"

echo "==> [3/4] Compiling 5 Taquin modules -> wasm32 -O3 object (100% pure-al, ZERO Swift/C/clang)..."
"$AL_BIN" build --emit=obj --target wasm32 -O3 "${FILES[@]}" -o "$TMP_DIR/taquin.o"

echo "==> [4/4] Linking minimal standalone docs/taquin.wasm..."
"$WASM_LD" \
  --no-entry \
  --stack-first \
  -z stack-size=65536 \
  --initial-memory=2097152 \
  --max-memory=4194304 \
  --export=taquin3_verify \
  --export=taquin4_verify \
  --export=Taquin__Width3__manhattan \
  --export=Taquin__Width3__inversions \
  --export=Taquin__Width3__is_solvable \
  --export=Taquin__Width4__manhattan \
  --export=Taquin__Width4__inversions \
  --export=Taquin__Width4__is_solvable \
  --export=generate_3x3 \
  --export=generate_4x4 \
  --export=solve_3x3 \
  --export=solve_4x4 \
  --export=any_manhattan \
  --export=any_disorder \
  --export=any_inversions \
  --export=any_is_solvable \
  --export=any_generate \
  --export=any_solve_constructive \
  --export=wd_init \
  --export=solve_4x4_wd \
  --export=generate_4x4_fast \
  --export-memory \
  --gc-sections \
  --strip-all \
  -O3 \
  "$TMP_DIR/taquin.o" \
  -o "$ROOT_DIR/docs/taquin.wasm"

ls -lh "$ROOT_DIR/docs/taquin.wasm"
echo "Built $ROOT_DIR/docs/taquin.wasm successfully."

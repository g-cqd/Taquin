# Taquin — Jeu de Taquin

> Play and solve the 1874 sliding puzzle (3×3 to 10×10) compiled from al to WebAssembly.

[Taquin1874](./)

[Classic JS ↗](../)

Jeu de Taquin · 1874

## Taquin

Invented by postmaster Noyes Palmer Chapman in 1874 and popularized worldwide in 1880 as the 15-puzzle. When Sam Loyd offered $1,000 for solving the swapped 14–15 board, William Woolsey Johnson and William E. Story had already proved by permutation parity that half of all tile arrangements live forever in a disconnected orbit.

## Puzzle

Loading WebAssembly…

Highlight placed

−3×3+

Moves 0

Manhattan 0

Disorder 1

Inversions 0

New BoardSolveStepPlayReset

Use arrow keys, swipe, or click a tile — or press Solve.

## Steps

Solution—Your Moves0

## Move Manhattan Disorder Inversions

Press Solve to compute every step, or move a tile to record your path.

## Under the Hood

This edition runs natively in a 30 KB WebAssembly module compiled directly from al, with zero JavaScript generation or solving logic. Every board from 3×3 to 10×10 is uniformly sampled in a single O(N²) pass and solved right in the browser.

Language al (generic Taquin\<W: BoardWidth>, WalkingDistance, ConstructiveSolver)

Binary 30 KB standalone wasm32 · 24,964-state WD table built in ~1.6 ms at boot

Generation Lemire (2019) unbiased multiply-high + Johnson & Story (1879) O(1) parity bijection

Solver Optimal IDA\* (3×3) · Optimal WD+LC IDA\* (4×4) · Layer + optimal 3×3 (5×5–10×10)

Verification FormalSAT bit-precise proofs (bounds, shifts, overflow) + move-by-move check

Frontend Esperluette Swiss Ledger + Ampersand reactive signals

Taquin · Compiled from al to WebAssembly [Classic JS ↗](../)

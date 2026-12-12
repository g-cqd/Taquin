# Taquin — Jeu de Taquin

> Play and solve the 1874 sliding puzzle (3×3 to 10×10) with an optimal IDA* solver compiled from al to WebAssembly.

[Taquin1874](./)

[Classic JS ↗](../)

Jeu de Taquin · 1874

## Taquin

Invented by postmaster Noyes Palmer Chapman in 1874 and popularized worldwide in 1880 as the 15-puzzle, the jeu de taquin sparked one of mathematics' most famous challenges when Sam Loyd offered $1,000 for solving the swapped 14–15 board — a state William Woolsey Johnson and William E. Story had already proved impossible by permutation parity. Half of all tile arrangements are solvable; the other half live forever in a disconnected orbit.

## Puzzle

Loading WebAssembly…

−3×3+

New BoardSolveStepPlayReset

Highlight placed tiles

Click Solve (IDA\*) or move tiles with arrows, swipe, or click.

Moves 0

Manhattan 0

Disorder 1

Inversions 0

## Steps

Solution—Your Moves0

## Move Manhattan Disorder Inversions

Click Solve (IDA\*) to inspect every optimal step, or make a move to record your path.

## Under the Hood

This edition runs 100% natively in WebAssembly compiled directly from al — with zero JavaScript generator or solver code. Boards from 3×3 to 10×10 are generated in a single O(N²) pass via Lemire’s unbiased multiply-high sampling and Johnson & Story’s O(1) parity bijection, solved optimally by IDA\* on 3×3 and by Takahashi’s 24,964-state Walking Distance fused with axis-decomposed Linear Conflict on 4×4 (with an instant layer-by-layer + optimal-3×3 constructive solver for 5×5–10×10) inside one 30 KB module.

Language al (pure generic Taquin\<W: BoardWidth> + WalkingDistance + ConstructiveSolver)

Binary 30 KB standalone wasm32 (24,964-state WD table built in ~1.6 ms at boot)

Generation Lemire (2019) unbiased multiply-high + Johnson & Story (1879) O(1) parity bijection

Solver Optimal IDA\* (3×3) · Optimal WD+LC IDA\* (4×4) · Layer + optimal 3×3 (5×5–10×10)

Verification FormalSAT bit-precise proofs (bounds, shifts, overflow) + move-by-move check

Frontend Esperluette Swiss Ledger + Ampersand reactive signals

Taquin · Compiled from al to WebAssembly [Classic JS ↗](../)

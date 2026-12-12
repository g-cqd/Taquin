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

New BoardSolve (IDA\*)StepPlayReset

Highlight placed tiles

Click Solve (IDA\*) or move tiles with arrows, swipe, or click.

Moves 0

Manhattan 0

Disorder 1

Inversions 0

## Steps

Optimal Path—Your Moves0

## Move Manhattan Disorder Inversions

Click Solve (IDA\*) to inspect every optimal step, or make a move to record your path.

## Under the Hood

This edition runs 100% natively in WebAssembly compiled directly from al — with zero JavaScript generator or solver code. 3×3 and 4×4 grids execute in bit-packed 64-bit registers using pure-generic Taquin\<W: BoardWidth> specializations verified by FormalSAT, while 5×5 through 10×10 grids run through the general Span\<u8> engine in the same 15 KB module.

Language al (pure generic Taquin\<W: BoardWidth> + TaquinAny)

Binary 15 KB standalone wasm32 (zero runtime dependencies)

Verification FormalSAT bit-precise proofs (bounds, shifts, overflow)

Solver Optimal IDA\* (incremental Manhattan + Linear Conflict)

Frontend Esperluette Swiss Ledger + Ampersand reactive signals

Taquin · Compiled from al to WebAssembly [Classic JS ↗](../)

// style:disable:file lint naming_convention, file_length, function_body_length, cyclomatic_complexity -- WASM C-ABI export names match docs/taquin-wasm.js
safe mod aemi.benchmarks.taquin_solver

/// Cross-module links to the FormalSAT-proven specializations in `taquin_board.al`.
native fun SplitMix64__step(_ state: u64) -> u64
native fun SplitMix64__mix(_ state: u64) -> u64

native fun Taquin__Width3__goal() -> u64
native fun Taquin__Width3__get_tile(_ board: u64, at pos: usize) -> u8
native fun Taquin__Width3__swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
native fun Taquin__Width3__slide_blank(_ board: u64, blank: usize, next: usize) -> u64
native fun Taquin__Width3__find_blank(_ board: u64) -> usize
native fun Taquin__Width3__tile_manhattan(_ tile: u8, at pos: usize) -> u32
native fun Taquin__Width3__manhattan(_ board: u64) -> u32
native fun Taquin__Width3__linear_conflict(_ board: u64) -> u32
native fun Taquin__Width3__is_solvable(_ board: u64) -> bool
native fun Taquin__Width3__step_blank(_ blank: usize, dir: u8) -> usize
native fun Taquin__Width3__next_linear_conflict(
    _ board: u64,
    _ next_board: u64,
    blank: usize,
    next: usize,
    dir: u8,
    lc: u32,
) -> u32

native fun Taquin__Width4__goal() -> u64
native fun Taquin__Width4__get_tile(_ board: u64, at pos: usize) -> u8
native fun Taquin__Width4__swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
native fun Taquin__Width4__slide_blank(_ board: u64, blank: usize, next: usize) -> u64
native fun Taquin__Width4__find_blank(_ board: u64) -> usize
native fun Taquin__Width4__tile_manhattan(_ tile: u8, at pos: usize) -> u32
native fun Taquin__Width4__manhattan(_ board: u64) -> u32
native fun Taquin__Width4__linear_conflict(_ board: u64) -> u32
native fun Taquin__Width4__is_solvable(_ board: u64) -> bool
native fun Taquin__Width4__step_blank(_ blank: usize, dir: u8) -> usize
native fun Taquin__Width4__next_linear_conflict(
    _ board: u64,
    _ next_board: u64,
    blank: usize,
    next: usize,
    dir: u8,
    lc: u32,
) -> u32

/// Protocol-oriented packed board operations — monomorphized per width with zero runtime dispatch!
pub protocol PackedBoardOps {
    static fun width() -> usize
    static fun goal() -> u64
    static fun get_tile(_ board: u64, at pos: usize) -> u8
    static fun swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
    static fun slide_blank(_ board: u64, blank: usize, next: usize) -> u64
    static fun find_blank(_ board: u64) -> usize
    static fun tile_md(_ tile: u8, at pos: usize) -> u32
    static fun manhattan(_ board: u64) -> u32
    static fun linear_conflict(_ board: u64) -> u32
    static fun is_solvable(_ board: u64) -> bool
    static fun step_blank(_ blank: usize, dir: u8) -> usize
    static fun next_lc(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32
}

struct SolverWidth3: PackedBoardOps {
    static fun width() -> usize {
        3
    }
    static fun goal() -> u64 {
        Taquin__Width3__goal()
    }
    static fun get_tile(_ board: u64, at pos: usize) -> u8 {
        Taquin__Width3__get_tile(board, at: pos)
    }
    static fun swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64 {
        Taquin__Width3__swap_cells(board, a, b)
    }
    static fun slide_blank(_ board: u64, blank: usize, next: usize) -> u64 {
        Taquin__Width3__slide_blank(board, blank: blank, next: next)
    }
    static fun find_blank(_ board: u64) -> usize {
        Taquin__Width3__find_blank(board)
    }
    static fun tile_md(_ tile: u8, at pos: usize) -> u32 {
        Taquin__Width3__tile_manhattan(tile, at: pos)
    }
    static fun manhattan(_ board: u64) -> u32 {
        Taquin__Width3__manhattan(board)
    }
    static fun linear_conflict(_ board: u64) -> u32 {
        Taquin__Width3__linear_conflict(board)
    }
    static fun is_solvable(_ board: u64) -> bool {
        Taquin__Width3__is_solvable(board)
    }
    static fun step_blank(_ blank: usize, dir: u8) -> usize {
        Taquin__Width3__step_blank(blank, dir: dir)
    }
    static fun next_lc(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32 {
        Taquin__Width3__next_linear_conflict(board, next_board, blank: blank, next: next, dir: dir, lc: lc)
    }
}

struct SolverWidth4: PackedBoardOps {
    static fun width() -> usize {
        4
    }
    static fun goal() -> u64 {
        Taquin__Width4__goal()
    }
    static fun get_tile(_ board: u64, at pos: usize) -> u8 {
        Taquin__Width4__get_tile(board, at: pos)
    }
    static fun swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64 {
        Taquin__Width4__swap_cells(board, a, b)
    }
    static fun slide_blank(_ board: u64, blank: usize, next: usize) -> u64 {
        Taquin__Width4__slide_blank(board, blank: blank, next: next)
    }
    static fun find_blank(_ board: u64) -> usize {
        Taquin__Width4__find_blank(board)
    }
    static fun tile_md(_ tile: u8, at pos: usize) -> u32 {
        Taquin__Width4__tile_manhattan(tile, at: pos)
    }
    static fun manhattan(_ board: u64) -> u32 {
        Taquin__Width4__manhattan(board)
    }
    static fun linear_conflict(_ board: u64) -> u32 {
        Taquin__Width4__linear_conflict(board)
    }
    static fun is_solvable(_ board: u64) -> bool {
        Taquin__Width4__is_solvable(board)
    }
    static fun step_blank(_ blank: usize, dir: u8) -> usize {
        Taquin__Width4__step_blank(blank, dir: dir)
    }
    static fun next_lc(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32 {
        Taquin__Width4__next_linear_conflict(board, next_board, blank: blank, next: next, dir: dir, lc: lc)
    }
}

/// Purely generic generator & optimal IDA* solver (`TaquinEngine<SolverWidth3>`, `TaquinEngine<SolverWidth4>`).
pub struct TaquinEngine<W: PackedBoardOps> {
    /// Sentinel value for pruned IDA* branches.
    pub static fun inf() -> u32 {
        0x7FFFFFFF
    }

    /// Generates `out.count` uniformly solvable packed boards starting from `seed`.
    pub static fun generate_batch(seed: u64, out: inout Span<u64>) -> u64
    spec { effects div } {
        let start_goal: u64 = W.goal()
        let cells: usize = W.width() *% W.width()
        var st: u64 = seed
        var checksum: u64 = 0
        for idx in 0..out.count {
            var board: u64 = start_goal
            for true {
                board = start_goal
                var rem: usize = cells -% 1
                for rem > 0 invariant rem < cells {
                    st = SplitMix64__step(st)
                    let j: usize = (SplitMix64__mix(st) % ((rem +% 1) as u64)) as usize
                    board = W.swap_cells(board, rem, j)
                    rem -= 1
                }
                if W.is_solvable(board) {
                    break
                }
            }
            out[idx] = board
            checksum ^= board
        }
        checksum
    }

    private static fun ida_dfs(
        _ board: u64,
        blank: usize,
        md: u32,
        lc: u32,
        g: u32,
        bound: u32,
        last_dir: u8,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    ) -> u32
    spec {
        effects div
        requires stats.count >= 2
    } {
        stats[0] = stats[0] +% 1
        let f: u32 = g +% md +% lc
        if f > bound {
            return f
        }
        if md == 0 {
            stats[1] = g as u64
            return 0
        }
        let cells: usize = W.width() *% W.width()
        var min_over: u32 = TaquinEngine<W>.inf()
        for d in 0..4 {
            let dir: u8 = d as u8
            if last_dir < 4 && dir == (last_dir ^ 1) {
                continue
            }
            let next: usize = W.step_blank(blank, dir: dir)
            if next < cells {
                let tile: u8 = W.get_tile(board, at: next)
                let next_md: u32 = (md -% W.tile_md(tile, at: next)) +% W.tile_md(tile, at: blank)
                let ng: u32 = g +% 1
                let f_md: u32 = ng +% next_md
                if f_md > bound {
                    stats[0] = stats[0] +% 1
                    if f_md < min_over {
                        min_over = f_md
                    }
                    continue
                }
                let next_board: u64 = W.slide_blank(board, blank: blank, next: next)
                let next_lc: u32 = W.next_lc(board, next_board, blank: blank, next: next, dir: dir, lc: lc)
                let f_full: u32 = f_md +% next_lc
                if f_full > bound {
                    stats[0] = stats[0] +% 1
                    if f_full < min_over {
                        min_over = f_full
                    }
                    continue
                }
                let t: u32 = TaquinEngine<W>.ida_dfs(
                    next_board,
                    blank: next,
                    md: next_md,
                    lc: next_lc,
                    g: ng,
                    bound: bound,
                    last_dir: dir,
                    &path_out,
                    &stats,
                )
                if t == 0 {
                    if (g as usize) < path_out.count {
                        path_out[g as usize] = dir
                    }
                    return 0
                }
                if t < min_over {
                    min_over = t
                }
            }
        }
        min_over
    }

    /// Solves `board` optimally with IDA* (Manhattan + Linear Conflict), writing moves into `path_out`.
    pub static fun solve(_ board: u64, path_out: inout Span<u8>, stats: inout Span<u64>) -> u32
    spec {
        effects div
        requires stats.count >= 2
    } {
        let md: u32 = W.manhattan(board)
        let lc: u32 = W.linear_conflict(board)
        if md == 0 {
            stats[1] = 0
            return 0
        }
        let blank: usize = W.find_blank(board)
        var bound: u32 = md +% lc
        for true {
            let t: u32 = TaquinEngine<W>.ida_dfs(
                board,
                blank: blank,
                md: md,
                lc: lc,
                g: 0,
                bound: bound,
                last_dir: 4,
                &path_out,
                &stats,
            )
            if t == 0 {
                return stats[1] as u32
            }
            if t >= TaquinEngine<W>.inf() {
                return TaquinEngine<W>.inf()
            }
            bound = t
        }
        TaquinEngine<W>.inf()
    }
}

/// Public WASM exports instantiating pure generic `TaquinEngine<SolverWidth3>` & `TaquinEngine<SolverWidth4>`.
pub fun generate_3x3(seed: u64, out: inout Span<u64>) -> u64
spec { effects div } {
    TaquinEngine<SolverWidth3>.generate_batch(seed: seed, &out)
}

/// Generates a batch of solvable 4x4 packed boards.
pub fun generate_4x4(seed: u64, out: inout Span<u64>) -> u64
spec { effects div } {
    TaquinEngine<SolverWidth4>.generate_batch(seed: seed, &out)
}

/// Optimal IDA* solver for 3x3 packed boards.
pub fun solve_3x3(_ board: u64, path_out: inout Span<u8>, stats: inout Span<u64>) -> u32
spec {
    effects div
    requires stats.count >= 2
} {
    TaquinEngine<SolverWidth3>.solve(board, &path_out, &stats)
}

/// Optimal IDA* (Manhattan + Linear Conflict) solver for 4x4 packed boards.
pub fun solve_4x4(_ board: u64, path_out: inout Span<u8>, stats: inout Span<u64>) -> u32
spec {
    effects div
    requires stats.count >= 2
} {
    TaquinEngine<SolverWidth4>.solve(board, &path_out, &stats)
}

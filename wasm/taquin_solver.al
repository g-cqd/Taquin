draft mod aemi.benchmarks.taquin_solver

/// Pure generic board-dimension protocol (zero `#` or `const` annotations!).
pub protocol BoardWidth {
    fun width() -> usize
}

struct SolverWidth3: BoardWidth {
    fun width() -> usize { 3 }
}

struct SolverWidth4: BoardWidth {
    fun width() -> usize { 4 }
}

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
native fun Taquin__Width3__next_linear_conflict(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32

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
native fun Taquin__Width4__next_linear_conflict(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32

/// Purely generic generator & optimal IDA* solver (`TaquinEngine<Width3>` & `TaquinEngine<Width4>`).
///
/// Zero `#` comptime markers: `al` infers `W.width()` at compile time, folds every dead branch,
/// and eliminates all runtime divisions in both generation and IDA* solving.
pub struct TaquinEngine<W: BoardWidth> {
    pub fun inf() -> u32 { 0x7FFFFFFF }

    fun goal() -> u64 { if W.width() == 3 { Taquin__Width3__goal() } else { Taquin__Width4__goal() } }
    fun get_tile(_ b: u64, at p: usize) -> u8 { if W.width() == 3 { Taquin__Width3__get_tile(b, at: p) } else { Taquin__Width4__get_tile(b, at: p) } }
    fun swap_cells(_ b: u64, _ i: usize, _ j: usize) -> u64 { if W.width() == 3 { Taquin__Width3__swap_cells(b, i, j) } else { Taquin__Width4__swap_cells(b, i, j) } }
    fun slide_blank(_ b: u64, blank: usize, next: usize) -> u64 { if W.width() == 3 { Taquin__Width3__slide_blank(b, blank: blank, next: next) } else { Taquin__Width4__slide_blank(b, blank: blank, next: next) } }
    fun find_blank(_ b: u64) -> usize { if W.width() == 3 { Taquin__Width3__find_blank(b) } else { Taquin__Width4__find_blank(b) } }
    fun tile_md(_ t: u8, at p: usize) -> u32 { if W.width() == 3 { Taquin__Width3__tile_manhattan(t, at: p) } else { Taquin__Width4__tile_manhattan(t, at: p) } }
    fun manhattan(_ b: u64) -> u32 { if W.width() == 3 { Taquin__Width3__manhattan(b) } else { Taquin__Width4__manhattan(b) } }
    fun linear_conflict(_ b: u64) -> u32 { if W.width() == 3 { Taquin__Width3__linear_conflict(b) } else { Taquin__Width4__linear_conflict(b) } }
    fun is_solvable(_ b: u64) -> bool { if W.width() == 3 { Taquin__Width3__is_solvable(b) } else { Taquin__Width4__is_solvable(b) } }
    fun step_blank(_ blank: usize, dir: u8) -> usize { if W.width() == 3 { Taquin__Width3__step_blank(blank, dir: dir) } else { Taquin__Width4__step_blank(blank, dir: dir) } }
    fun next_lc(_ b: u64, _ nb: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32 {
        if W.width() == 3 {
            Taquin__Width3__next_linear_conflict(b, nb, blank: blank, next: next, dir: dir, lc: lc)
        } else {
            Taquin__Width4__next_linear_conflict(b, nb, blank: blank, next: next, dir: dir, lc: lc)
        }
    }

    pub fun generate_batch(seed: u64, mut out: Span<u64>) -> u64
    spec { effects div } {
        let start_goal: u64 = TaquinEngine<W>.goal()
        var st: u64 = seed
        var checksum: u64 = 0
        for idx in 0..out.len {
            var board: u64 = start_goal
            for true {
                board = start_goal
                var rem: usize = (W.width() * W.width()) - 1
                for rem > 0 {
                    st = SplitMix64__step(st)
                    let j: usize = (SplitMix64__mix(st) % ((rem + 1) as u64)) as usize
                    board = TaquinEngine<W>.swap_cells(board, rem, j)
                    rem -= 1
                }
                if TaquinEngine<W>.is_solvable(board) { break }
            }
            out[idx] = board
            checksum = checksum ^ board
        }
        checksum
    }

    fun ida_dfs(_ board: u64, blank: usize, md: u32, lc: u32, g: u32, bound: u32, last_dir: u8, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        stats[0] = stats[0] +% 1
        let f: u32 = g +% md +% lc
        if f > bound { return f }
        if md == 0 {
            stats[1] = g as u64
            return 0
        }
        var min_over: u32 = TaquinEngine<W>.inf()
        for d in 0..4 {
            let dir: u8 = d as u8
            if last_dir < 4 && dir == (last_dir ^ 1) { continue }
            let next: usize = TaquinEngine<W>.step_blank(blank, dir: dir)
            if next < W.width() * W.width() {
                let tile: u8 = TaquinEngine<W>.get_tile(board, at: next)
                let next_board: u64 = TaquinEngine<W>.slide_blank(board, blank: blank, next: next)
                let next_md: u32 = (md -% TaquinEngine<W>.tile_md(tile, at: next)) +% TaquinEngine<W>.tile_md(tile, at: blank)
                let next_lc: u32 = TaquinEngine<W>.next_lc(board, next_board, blank: blank, next: next, dir: dir, lc: lc)
                let t: u32 = TaquinEngine<W>.ida_dfs(next_board, blank: next, md: next_md, lc: next_lc, g: g +% 1, bound: bound, last_dir: dir, mut path_out, mut stats)
                if t == 0 {
                    path_out[g as usize] = dir
                    return 0
                }
                if t < min_over { min_over = t }
            }
        }
        min_over
    }

    pub fun solve(_ board: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        let md: u32 = TaquinEngine<W>.manhattan(board)
        let lc: u32 = TaquinEngine<W>.linear_conflict(board)
        if md == 0 {
            stats[1] = 0
            return 0
        }
        let blank: usize = TaquinEngine<W>.find_blank(board)
        var bound: u32 = md +% lc
        for true {
            let t: u32 = TaquinEngine<W>.ida_dfs(board, blank: blank, md: md, lc: lc, g: 0, bound: bound, last_dir: 4, mut path_out, mut stats)
            if t == 0 { return stats[1] as u32 }
            if t >= TaquinEngine<W>.inf() { return TaquinEngine<W>.inf() }
            bound = t
        }
        TaquinEngine<W>.inf()
    }
}

/// Public entry points instantiating pure generic `TaquinEngine<SolverWidth3>` & `TaquinEngine<SolverWidth4>`!
pub fun generate_3x3(seed: u64, mut out: Span<u64>) -> u64
spec { effects div } { TaquinEngine<SolverWidth3>.generate_batch(seed: seed, mut out) }

pub fun generate_4x4(seed: u64, mut out: Span<u64>) -> u64
spec { effects div } { TaquinEngine<SolverWidth4>.generate_batch(seed: seed, mut out) }

pub fun solve_3x3(_ board: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
spec { effects div } { TaquinEngine<SolverWidth3>.solve(board, mut path_out, mut stats) }

pub fun solve_4x4(_ board: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
spec { effects div } { TaquinEngine<SolverWidth4>.solve(board, mut path_out, mut stats) }

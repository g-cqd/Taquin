mod aemi.benchmarks.taquin_board

/// Pure generic board-dimension protocol — zero `#` or `const` annotations!
/// `al` automatically infers compile-time invariants from pure conforming implementations.
pub protocol BoardWidth {
    fun width() -> usize
    fun goal() -> u64
}

pub struct Width3: BoardWidth {
    pub fun width() -> usize { 3 }
    pub fun goal() -> u64 { 0x0000000087654321 }
}

pub struct Width4: BoardWidth {
    pub fun width() -> usize { 4 }
    pub fun goal() -> u64 { 0x0FEDCBA987654321 }
}

/// Deterministic SplitMix64 PRNG (byte-for-byte identical across al, Rust, and Swift).
pub struct SplitMix64 {
    pub fun step(_ state: u64) -> u64 { state +% 0x9E3779B97F4A7C15 }

    pub fun mix(_ state: u64) -> u64 {
        let z1: u64 = (state ^ (state >> 30)) *% 0xBF58476D1CE4E5B9
        let z2: u64 = (z1 ^ (z1 >> 27)) *% 0x94D049BB133111EB
        z2 ^ (z2 >> 31)
    }
}

/// Purely generic, formally verified packed 64-bit `W × W` Taquin board (`Taquin<Width3>`, `Taquin<Width4>`).
///
/// Zero comptime annotations: `al` infers `W.width()` and `W.goal()` as compile-time constants
/// during monomorphization, folds all bounds/branches, and proves every specialization in FormalSAT.
pub struct Taquin<W: BoardWidth> {
    pub fun goal() -> u64 { W.goal() }

    pub fun get_tile(_ board: u64, at pos: usize) -> u8
    spec {
        requires pos < W.width() * W.width()
        ensures  result <= 15
    } {
        ((board >> ((pos as u64) * 4)) & 15) as u8
    }

    pub fun swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
    spec {
        requires a < W.width() * W.width() && b < W.width() * W.width()
        ensures  (a == b) ==> (result == board)
    } {
        let sa: u64 = (a as u64) * 4
        let sb: u64 = (b as u64) * 4
        let diff: u64 = ((board >> sa) & 15) ^ ((board >> sb) & 15)
        board ^ (diff << sa) ^ (diff << sb)
    }

    pub fun slide_blank(_ board: u64, blank: usize, next: usize) -> u64
    spec {
        requires blank < W.width() * W.width() && next < W.width() * W.width()
    } {
        let sb: u64 = (blank as u64) * 4
        let sn: u64 = (next as u64) * 4
        let tile: u64 = (board >> sn) & 15
        (board ^ (tile << sn)) | (tile << sb)
    }

    pub fun find_blank(_ board: u64) -> usize {
        for i in 0..(W.width() * W.width()) {
            if Taquin<W>.get_tile(board, at: i) == 0 { return i }
        }
        0
    }

    pub fun abs_diff(_ a: u32, _ b: u32) -> u32
    spec {
        requires a <= 15 && b <= 15
        ensures  result <= 15
        ensures  (a >= b) ==> (result == a - b)
        ensures  (a < b) ==> (result == b - a)
    } {
        a >= b ? (a - b) : (b - a)
    }

    pub fun tile_manhattan(_ tile: u8, at pos: usize) -> u32
    spec {
        requires pos < W.width() * W.width() && (tile as usize) < W.width() * W.width()
        ensures  result <= 6
    } {
        if tile == 0 {
            0
        } else {
            let target: u32 = (tile as u32) - 1
            let w: u32 = W.width() as u32
            let p: u32 = pos as u32
            Taquin<W>.abs_diff(p % w, target % w) + Taquin<W>.abs_diff(p / w, target / w)
        }
    }

    pub fun manhattan(_ board: u64) -> u32 {
        var total: u32 = 0
        for pos in 0..(W.width() * W.width()) {
            total += Taquin<W>.tile_manhattan(Taquin<W>.get_tile(board, at: pos), at: pos)
        }
        total
    }

    pub fun row_conflict(_ board: u64, row r: usize) -> u32
    spec {
        requires r < W.width()
    } {
        let base: usize = r * W.width()
        let lo: u8 = (base + 1) as u8
        let hi: u8 = (base + W.width()) as u8
        var c: u32 = 0
        for i in 0..W.width() {
            let t1: u8 = Taquin<W>.get_tile(board, at: base + i)
            if t1 >= lo && t1 <= hi {
                for j in (i + 1)..W.width() {
                    let t2: u8 = Taquin<W>.get_tile(board, at: base + j)
                    if t2 >= lo && t2 <= hi && t1 > t2 { c += 2 }
                }
            }
        }
        c
    }

    pub fun col_conflict(_ board: u64, col: usize) -> u32
    spec {
        requires col < W.width()
    } {
        let w8: u8 = W.width() as u8
        let col8: u8 = col as u8
        var c: u32 = 0
        for i in 0..W.width() {
            let t1: u8 = Taquin<W>.get_tile(board, at: i * W.width() + col)
            if t1 != 0 && ((t1 - 1) % w8) == col8 {
                for j in (i + 1)..W.width() {
                    let t2: u8 = Taquin<W>.get_tile(board, at: j * W.width() + col)
                    if t2 != 0 && ((t2 - 1) % w8) == col8 && t1 > t2 { c += 2 }
                }
            }
        }
        c
    }

    pub fun linear_conflict(_ board: u64) -> u32 {
        var total: u32 = 0
        for idx in 0..W.width() {
            total += Taquin<W>.row_conflict(board, row: idx)
            total += Taquin<W>.col_conflict(board, col: idx)
        }
        total
    }

    pub fun inversions(_ board: u64) -> u32 {
        var inv: u32 = 0
        for i in 0..(W.width() * W.width()) {
            let a: u8 = Taquin<W>.get_tile(board, at: i)
            if a != 0 {
                for j in (i + 1)..(W.width() * W.width()) {
                    let b: u8 = Taquin<W>.get_tile(board, at: j)
                    if b != 0 && a > b { inv += 1 }
                }
            }
        }
        inv
    }

    pub fun is_solvable(_ board: u64) -> bool {
        let inv: u32 = Taquin<W>.inversions(board)
        if (W.width() & 1) == 1 { return (inv & 1) == 0 }
        let blank: usize = Taquin<W>.find_blank(board)
        let row_from_bottom: usize = W.width() - (blank / W.width())
        ((row_from_bottom & 1) == 1) == ((inv & 1) == 0)
    }

    pub fun step_blank(_ blank: usize, dir: u8) -> usize
    spec {
        requires blank < W.width() * W.width()
    } {
        let x: usize = blank % W.width()
        let y: usize = blank / W.width()
        if dir == 0 { return x > 0 ? (blank - 1) : 99 }
        if dir == 1 { return (x + 1) < W.width() ? (blank + 1) : 99 }
        if dir == 2 { return y > 0 ? (blank - W.width()) : 99 }
        (y + 1) < W.width() ? (blank + W.width()) : 99
    }

    pub fun next_linear_conflict(_ board: u64, _ next_board: u64, blank: usize, next: usize, dir: u8, lc: u32) -> u32
    spec {
        requires blank < W.width() * W.width() && next < W.width() * W.width() && lc <= 128
    } {
        if dir < 2 {
            let c1: usize = blank % W.width()
            let c2: usize = next % W.width()
            let old_c: u32 = Taquin<W>.col_conflict(board, col: c1) + Taquin<W>.col_conflict(board, col: c2)
            let new_c: u32 = Taquin<W>.col_conflict(next_board, col: c1) + Taquin<W>.col_conflict(next_board, col: c2)
            return (lc -% old_c) +% new_c
        }
        let r1: usize = blank / W.width()
        let r2: usize = next / W.width()
        let old_r: u32 = Taquin<W>.row_conflict(board, row: r1) + Taquin<W>.row_conflict(board, row: r2)
        let new_r: u32 = Taquin<W>.row_conflict(next_board, row: r1) + Taquin<W>.row_conflict(next_board, row: r2)
        (lc -% old_r) +% new_r
    }

    pub fun verify_solution(_ start: u64, _ moves: Span<u8>, move_len: usize) -> bool
    spec {
        requires move_len <= moves.len
    } {
        let goal: u64 = Taquin<W>.goal()
        var board: u64 = start
        var blank: usize = Taquin<W>.find_blank(board)
        for i in 0..move_len {
            let next: usize = Taquin<W>.step_blank(blank, dir: moves[i])
            if next >= W.width() * W.width() { return false }
            board = Taquin<W>.slide_blank(board, blank: blank, next: next)
            blank = next
        }
        board == goal
    }
}

/// Pure generic instantiations (`Taquin<Width3>` & `Taquin<Width4>`), each proven by FormalSAT!
pub fun taquin3_verify(_ start: u64, _ moves: Span<u8>, move_len: usize) -> bool
spec { requires move_len <= moves.len } {
    Taquin<Width3>.verify_solution(start, moves, move_len: move_len)
}

pub fun taquin4_verify(_ start: u64, _ moves: Span<u8>, move_len: usize) -> bool
spec { requires move_len <= moves.len } {
    Taquin<Width4>.verify_solution(start, moves, move_len: move_len)
}

suite "Pure-Generic Taquin<Width3> & Taquin<Width4> Proven Invariants" {
    test "Taquin<Width3> and Taquin<Width4> goal states are solvable with zero heuristics" {
        let g3: u64 = Taquin<Width3>.goal()
        let g4: u64 = Taquin<Width4>.goal()
        Taquin<Width3>.is_solvable(g3)
            && Taquin<Width4>.is_solvable(g4)
            && Taquin<Width3>.manhattan(g3) == 0
            && Taquin<Width4>.manhattan(g4) == 0
            && Taquin<Width3>.linear_conflict(g3) == 0
            && Taquin<Width4>.linear_conflict(g4) == 0
    }

    test "swapping two non-zero tiles flips solvability parity on Taquin<Width3> and Taquin<Width4>" {
        let bad3: u64 = Taquin<Width3>.swap_cells(Taquin<Width3>.goal(), 0, 1)
        let bad4: u64 = Taquin<Width4>.swap_cells(Taquin<Width4>.goal(), 0, 1)
        let fixed4: u64 = Taquin<Width4>.swap_cells(bad4, 2, 3)
        !Taquin<Width3>.is_solvable(bad3)
            && !Taquin<Width4>.is_solvable(bad4)
            && Taquin<Width4>.is_solvable(fixed4)
            && Taquin<Width3>.manhattan(bad3) == 2
            && Taquin<Width3>.linear_conflict(bad3) == 2
    }
}

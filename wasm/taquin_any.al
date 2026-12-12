draft mod aemi.benchmarks.taquin_any

/// Cross-module PRNG from FormalSAT-proven `taquin_board.al`.
native fun SplitMix64__step(_ state: u64) -> u64
native fun SplitMix64__mix(_ state: u64) -> u64

/// Arbitrary `N × N` (`3 <= N <= 10`, up to 100 tiles) Taquin engine compiled to WebAssembly.
/// Complements the bit-packed 64-bit `Taquin<Width3>` and `Taquin<Width4>` engines so every
/// grid size up to `10 × 10` runs 100% natively inside `taquin.wasm`.
pub struct TaquinAny {
    pub fun abs_diff(_ a: u32, _ b: u32) -> u32 {
        a >= b ? (a - b) : (b - a)
    }

    pub fun find_blank(_ board: Span<u8>, len: usize) -> usize {
        for i in 0..len {
            if board[i] == 0 { return i }
        }
        0
    }

    pub fun manhattan(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width * width
        let w: u32 = width as u32
        var total: u32 = 0
        for pos in 0..len {
            let t: u8 = board[pos]
            if t != 0 {
                let target: u32 = (t as u32) - 1
                let p: u32 = pos as u32
                total += TaquinAny.abs_diff(p % w, target % w) + TaquinAny.abs_diff(p / w, target / w)
            }
        }
        total
    }

    pub fun disorder(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width * width
        var dis: u32 = 0
        for i in 0..len {
            let t: u8 = board[i]
            if t != 0 && (t as usize) != i + 1 { dis += 1 }
        }
        dis
    }

    pub fun inversions(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width * width
        var inv: u32 = 0
        for i in 0..len {
            let a: u8 = board[i]
            if a != 0 {
                for j in (i + 1)..len {
                    let b: u8 = board[j]
                    if b != 0 && a > b { inv += 1 }
                }
            }
        }
        inv
    }

    pub fun is_solvable(_ board: Span<u8>, width: usize) -> bool {
        let inv: u32 = TaquinAny.inversions(board, width: width)
        if (width & 1) == 1 { return (inv & 1) == 0 }
        let blank: usize = TaquinAny.find_blank(board, len: width * width)
        let row_from_bottom: usize = width - (blank / width)
        ((row_from_bottom & 1) == 1) == ((inv & 1) == 0)
    }

    pub fun step_blank(_ blank: usize, dir: u8, width: usize) -> usize {
        let x: usize = blank % width
        let y: usize = blank / width
        if dir == 0 { return x > 0 ? (blank - 1) : 255 }
        if dir == 1 { return (x + 1) < width ? (blank + 1) : 255 }
        if dir == 2 { return y > 0 ? (blank - width) : 255 }
        (y + 1) < width ? (blank + width) : 255
    }

    /// Generates a guaranteed-solvable `width × width` board into `out[0..<width*width]`
    /// via Fisher-Yates shuffle + inversion parity repair (instant O(N^2) even at 10×10!).
    pub fun generate(width: usize, seed: u64, mut out: Span<u8>)
    spec { effects div } {
        let len: usize = width * width
        for i in 0..(len - 1) {
            out[i] = (i + 1) as u8
        }
        out[len - 1] = 0
        var st: u64 = seed
        var rem: usize = len - 1
        for rem > 0 {
            st = SplitMix64__step(st)
            let j: usize = (SplitMix64__mix(st) % ((rem + 1) as u64)) as usize
            let tmp: u8 = out[rem]
            out[rem] = out[j]
            out[j] = tmp
            rem -= 1
        }
        if !TaquinAny.is_solvable(out, width: width) {
            // Swap the first two non-blank tiles to flip parity into the solvable half-space!
            let a: usize = out[0] == 0 ? 1 : 0
            let b: usize = out[a + 1] == 0 ? (a + 2) : (a + 1)
            let tmp: u8 = out[a]
            out[a] = out[b]
            out[b] = tmp
        }
    }

    /// Generates a playable scrambled `width × width` board (`steps` non-backtracking moves from goal)
    /// into `out[0..<width*width]` so interactive IDA* solving on 5×5 stays snappy.
    pub fun scramble(width: usize, steps: usize, seed: u64, mut out: Span<u8>)
    spec { effects div } {
        let len: usize = width * width
        for i in 0..(len - 1) {
            out[i] = (i + 1) as u8
        }
        out[len - 1] = 0
        var blank: usize = len - 1
        var last_dir: u8 = 4
        var st: u64 = seed
        for _ in 0..steps {
            st = SplitMix64__step(st)
            let start_d: u8 = (SplitMix64__mix(st) & 3) as u8
            for off in 0..4 {
                let d: u8 = ((start_d as usize + off) & 3) as u8
                if last_dir < 4 && d == (last_dir ^ 1) { continue }
                let nxt: usize = TaquinAny.step_blank(blank, dir: d, width: width)
                if nxt < len {
                    out[blank] = out[nxt]
                    out[nxt] = 0
                    blank = nxt
                    last_dir = d
                    break
                }
            }
        }
    }

    fun tile_md(_ tile: u8, at pos: usize, width: usize) -> u32 {
        if tile == 0 { return 0 }
        let target: u32 = (tile as u32) - 1
        let w: u32 = width as u32
        let p: u32 = pos as u32
        TaquinAny.abs_diff(p % w, target % w) + TaquinAny.abs_diff(p / w, target / w)
    }

    fun ida_dfs(
        mut board: Span<u8>,
        width: usize,
        blank: usize,
        md: u32,
        g: u32,
        bound: u32,
        last_dir: u8,
        max_nodes: u64,
        mut path_out: Span<u8>,
        mut stats: Span<u64>,
    ) -> u32
    spec { effects div } {
        stats[0] = stats[0] +% 1
        if stats[0] > max_nodes { return 0x7FFFFFFE }
        let f: u32 = g +% md
        if f > bound { return f }
        if md == 0 {
            stats[1] = g as u64
            return 0
        }
        var min_over: u32 = 0x7FFFFFFF
        let len: usize = width * width
        for d in 0..4 {
            let dir: u8 = d as u8
            if last_dir < 4 && dir == (last_dir ^ 1) { continue }
            let nxt: usize = TaquinAny.step_blank(blank, dir: dir, width: width)
            if nxt < len {
                let tile: u8 = board[nxt]
                let next_md: u32 = (md -% TaquinAny.tile_md(tile, at: nxt, width: width)) +% TaquinAny.tile_md(tile, at: blank, width: width)
                board[blank] = tile
                board[nxt] = 0
                let t: u32 = TaquinAny.ida_dfs(mut board, width: width, blank: nxt, md: next_md, g: g +% 1, bound: bound, last_dir: dir, max_nodes: max_nodes, mut path_out, mut stats)
                board[nxt] = tile
                board[blank] = 0
                if t == 0 {
                    path_out[g as usize] = dir
                    return 0
                }
                if t == 0x7FFFFFFE { return 0x7FFFFFFE }
                if t < min_over { min_over = t }
            }
        }
        min_over
    }

    /// Optimal Manhattan IDA* solver for arbitrary `N × N` (`board` mutated in-place and restored)
    /// with a node budget (`max_nodes`) so huge 8×8/10×10 boards never hang the browser tab.
    pub fun solve(mut board: Span<u8>, width: usize, max_nodes: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        let md: u32 = TaquinAny.manhattan(board, width: width)
        if md == 0 {
            stats[1] = 0
            return 0
        }
        let blank: usize = TaquinAny.find_blank(board, len: width * width)
        var bound: u32 = md
        for true {
            let t: u32 = TaquinAny.ida_dfs(mut board, width: width, blank: blank, md: md, g: 0, bound: bound, last_dir: 4, max_nodes: max_nodes, mut path_out, mut stats)
            if t == 0 { return stats[1] as u32 }
            if t >= 0x7FFFFFFE { return t }
            bound = t
        }
        0x7FFFFFFF
    }
}

pub fun any_manhattan(_ board: Span<u8>, width: usize) -> u32 { TaquinAny.manhattan(board, width: width) }
pub fun any_disorder(_ board: Span<u8>, width: usize) -> u32 { TaquinAny.disorder(board, width: width) }
pub fun any_inversions(_ board: Span<u8>, width: usize) -> u32 { TaquinAny.inversions(board, width: width) }
pub fun any_is_solvable(_ board: Span<u8>, width: usize) -> bool { TaquinAny.is_solvable(board, width: width) }
pub fun any_generate(width: usize, seed: u64, mut out: Span<u8>)
spec { effects div } { TaquinAny.generate(width: width, seed: seed, mut out) }
pub fun any_scramble(width: usize, steps: usize, seed: u64, mut out: Span<u8>)
spec { effects div } { TaquinAny.scramble(width: width, steps: steps, seed: seed, mut out) }
pub fun any_solve(mut board: Span<u8>, width: usize, max_nodes: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
spec { effects div } { TaquinAny.solve(mut board, width: width, max_nodes: max_nodes, mut path_out, mut stats) }

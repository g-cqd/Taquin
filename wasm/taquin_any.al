// style:disable:file lint naming_convention, file_length, function_body_length -- WASM C-ABI export names match docs/taquin-wasm.js
safe mod aemi.benchmarks.taquin_any

/// Cross-module PRNG from FormalSAT-proven `taquin_board.al`.
native fun SplitMix64__step(_ state: u64) -> u64
native fun SplitMix64__mix(_ state: u64) -> u64

/// Stateful Lemire (2019) unbiased multiply-high sampler over SplitMix64.
struct LemireRng {
    var state: u64

    init(_ seed: u64) {
        Self(state: seed)
    }

    mutating fun next_bounded(_ limit: u64) -> usize
    spec { effects div } {
        var m: u64 = 0
        for true {
            self.state = SplitMix64__step(self.state)
            let r: u64 = SplitMix64__mix(self.state) & 0xFFFFFFFF
            m = r *% limit
            let lo: u64 = m & 0xFFFFFFFF
            if lo >= limit || lo >= ((0x100000000 -% limit) % limit) {
                break
            }
        }
        (m >> 32) as usize
    }
}

/// Arbitrary `N × N` (`3 <= N <= 10`) board representation, metrics, and uniform Fisher-Yates
/// solvable board generator compiled to WebAssembly.
pub struct TaquinAny {
    /// Absolute difference `|a - b|`.
    pub static fun abs_diff(_ a: u32, _ b: u32) -> u32 {
        a >= b ? (a - b) : (b - a)
    }

    /// Locates `tile` in `board[0..<len]`.
    pub static fun find_tile(_ board: Span<u8>, len: usize, tile: u8) -> usize {
        for i in 0..len {
            if board[i] == tile {
                return i
            }
        }
        0
    }

    /// Computes Manhattan distance for an arbitrary `width × width` board.
    pub static fun manhattan(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width *% width
        let w: u32 = width as u32
        var total: u32 = 0
        for pos in 0..len {
            let t: u8 = board[pos]
            if t != 0 {
                let target: u32 = (t as u32) -% 1
                let p: u32 = pos as u32
                total += TaquinAny.abs_diff(p % w, target % w) +% TaquinAny.abs_diff(p / w, target / w)
            }
        }
        total
    }

    /// Counts misplaced non-blank tiles.
    pub static fun disorder(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width *% width
        var dis: u32 = 0
        for i in 0..len {
            let t: u8 = board[i]
            if t != 0 && (t as usize) != i +% 1 {
                dis += 1
            }
        }
        dis
    }

    /// Counts inversions across all non-blank tile pairs.
    pub static fun inversions(_ board: Span<u8>, width: usize) -> u32 {
        let len: usize = width *% width
        var inv: u32 = 0
        for i in 0..len {
            let a: u8 = board[i]
            if a != 0 {
                for j in (i +% 1)..len {
                    let b: u8 = board[j]
                    if b != 0 && a > b {
                        inv += 1
                    }
                }
            }
        }
        inv
    }

    /// Checks solvability parity for an arbitrary `width × width` board.
    pub static fun is_solvable(_ board: Span<u8>, width: usize) -> bool {
        let inv: u32 = TaquinAny.inversions(board, width: width)
        if (width & 1) == 1 {
            return (inv & 1) == 0
        }
        let blank: usize = TaquinAny.find_tile(board, len: width *% width, tile: 0)
        let row_from_bottom: usize = width -% (blank / width)
        ((row_from_bottom & 1) == 1) == ((inv & 1) == 0)
    }

    /// Steps the blank cell in `dir` (`255` if out of bounds).
    pub static fun step_blank(_ blank: usize, dir: u8, width: usize) -> usize
    spec {
        effects no_alloc, no_recursion
        requires width >= 2 && width <= 16
    } {
        let x: usize = blank % width
        let y: usize = blank / width
        switch dir {
            case 0 { x > 0 ? (blank -% 1) : 255 }
            case 1 { (x +% 1) < width ? (blank +% 1) : 255 }
            case 2 { y > 0 ? (blank -% width) : 255 }
            default { (y +% 1) < width ? (blank +% width) : 255 }
        }
    }

    /// Generates a truly uniform random solvable `width × width` board into `out[0..<width*width]`
    /// via Lemire (2019) unbiased multiply-high sampling + Johnson & Story (1879) O(1) parity
    /// bijection (single O(N²) pass, zero rejection retries, zero O(N⁴) inversion scans!).
    pub static fun generate(width: usize, seed: u64, out: inout Span<u8>)
    spec {
        effects div
        requires width >= 2 && width <= 16 && out.count >= width * width
    } {
        let len: usize = width * width
        for i in 0..(len -% 1) {
            out[i] = (i +% 1) as u8
        }
        out[len -% 1] = 0
        var rng = LemireRng(seed)
        var parity: u32 = 0
        var blank: usize = len -% 1
        var rem: usize = len -% 1
        for rem > 0 invariant rem < len {
            let j: usize = rng.next_bounded((rem +% 1) as u64)
            if j != rem && j < len {
                let tmp: u8 = out[rem]
                out[rem] = out[j]
                out[j] = tmp
                parity ^= 1
                if blank == rem {
                    blank = j
                } else if blank == j {
                    blank = rem
                }
            }
            rem -= 1
        }
        let bdist: usize = (width -% 1 -% (blank / width)) +% (width -% 1 -% (blank % width))
        if (parity ^ ((bdist & 1) as u32)) != 0 {
            let a: usize = blank == 0 ? 1 : 0
            let b: usize = (a +% 1) == blank ? (a +% 2) : (a +% 1)
            if a < len && b < len {
                let tmp: u8 = out[a]
                out[a] = out[b]
                out[b] = tmp
            }
        }
    }
}

/// WASM export: Manhattan distance for `width × width` board.
pub fun any_manhattan(_ board: Span<u8>, width: usize) -> u32 {
    TaquinAny.manhattan(board, width: width)
}

/// WASM export: misplaced-tile count for `width × width` board.
pub fun any_disorder(_ board: Span<u8>, width: usize) -> u32 {
    TaquinAny.disorder(board, width: width)
}

/// WASM export: inversion count for `width × width` board.
pub fun any_inversions(_ board: Span<u8>, width: usize) -> u32 {
    TaquinAny.inversions(board, width: width)
}

/// WASM export: solvability check for `width × width` board.
pub fun any_is_solvable(_ board: Span<u8>, width: usize) -> bool {
    TaquinAny.is_solvable(board, width: width)
}

/// WASM export: uniform O(N²) solvable board generator.
pub fun any_generate(width: usize, seed: u64, out: inout Span<u8>)
spec {
    effects div
    requires width >= 2 && width <= 16 && out.count >= width * width
} {
    TaquinAny.generate(width: width, seed: seed, &out)
}

/// Internal cross-module helper: locates `tile` in `board[0..<len]`.
pub fun any_find_tile(_ board: Span<u8>, len: usize, tile: u8) -> usize {
    TaquinAny.find_tile(board, len: len, tile: tile)
}

/// Internal cross-module helper: steps blank cell in `dir`.
pub fun any_step_blank(_ blank: usize, dir: u8, width: usize) -> usize
spec {
    effects no_alloc, no_recursion
    requires width >= 2 && width <= 16
} {
    TaquinAny.step_blank(blank, dir: dir, width: width)
}

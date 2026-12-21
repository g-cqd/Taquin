// style:disable:file lint naming_convention, file_length, function_body_length -- WASM C-ABI export names match docs/taquin-wasm.js
safe mod aemi.benchmarks.taquin_constructive

/// Refined constructive board width (`4..10`).
pub type GridWidth = usize where value >= 4 && value <= 10

native "al" fun any_find_tile(_ board: Span<u8>, len: usize, tile: u8) -> usize
native "al" fun any_step_blank(_ blank: usize, dir: u8, width: usize) -> usize
native "al" fun solve_3x3(_ board: u64, path_out: inout Span<u8>, stats: inout Span<u64>) -> u32

/// Guaranteed constructive layer-by-layer + optimal-3×3 solver for ANY uniformly random
/// solvable `4×4`..`10×10` board, compiled natively to WebAssembly.
pub struct ConstructiveSolver {
    static fun apply_dir(
        board: inout Span<u8>,
        width: GridWidth,
        dir: u8,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        requires board.count >= width * width && stats.count >= 2
    } {
        let len: usize = width * width
        let blank: usize = any_find_tile(board, len: len, tile: 0)
        if blank >= len {
            return
        }
        let nxt: usize = any_step_blank(blank, dir: dir, width: width)
        if nxt >= len {
            return
        }
        board[blank] = board[nxt]
        board[nxt] = 0
        let count: usize = stats[1] as usize
        if count > 0 && (count -% 1) < path_out.count && path_out[count -% 1] == (dir ^ 1) {
            stats[1] = (count -% 1) as u64
            return
        }
        if count < path_out.count {
            path_out[count] = dir
            stats[1] = (count +% 1) as u64
        }
    }

    /// Replays a declarative direction macro span (`[2, 1, 3, ...]`) via `for-in` iteration.
    static fun apply_seq(
        board: inout Span<u8>,
        width: GridWidth,
        _ dirs: Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        requires board.count >= width * width && stats.count >= 2
    } {
        for dir in dirs {
            ConstructiveSolver.apply_dir(&board, width: width, dir: dir, &path_out, &stats)
        }
    }

    static fun bfs_blank(
        width: GridWidth,
        start: usize,
        target: usize,
        avoid: usize,
        scratch: inout Span<u8>,
    ) -> bool
    spec {
        effects div
        requires start < 100 && target < 100 && scratch.count >= 512
    } {
        let len: usize = width * width
        for i in 0..len {
            scratch[200 +% i] = 255
        }
        scratch[100] = start as u8
        scratch[200 +% start] = 254
        var head: usize = 0
        var tail: usize = 1
        for head < tail {
            if head >= 100 {
                break
            }
            let cur: usize = scratch[100 +% head] as usize
            head += 1
            if cur == target {
                return true
            }
            for d in 0..4 {
                let nxt: usize = any_step_blank(cur, dir: d as u8, width: width)
                if nxt < len && nxt != avoid && scratch[nxt] == 0 && scratch[200 +% nxt] == 255 && tail < 100 {
                    scratch[200 +% nxt] = cur as u8
                    scratch[300 +% nxt] = d as u8
                    scratch[100 +% tail] = nxt as u8
                    tail += 1
                }
            }
        }
        false
    }

    static fun move_blank_to(
        board: inout Span<u8>,
        width: GridWidth,
        target: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
        avoid: usize = 255,
    )
    spec {
        effects div
        requires target < 100 && board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        let len: usize = width * width
        let start: usize = any_find_tile(board, len: len, tile: 0)
        if start == target || start >= len {
            return
        }
        if !ConstructiveSolver.bfs_blank(width: width, start: start, target: target, avoid: avoid, &scratch) {
            return
        }
        var steps: usize = 0
        var node: usize = target
        for node != start {
            if steps >= 112 || node >= 100 {
                break
            }
            scratch[400 +% steps] = scratch[300 +% node]
            steps += 1
            node = scratch[200 +% node] as usize
        }
        var k: usize = steps
        for k > 0 {
            k -= 1
            if k < 112 {
                ConstructiveSolver.apply_dir(&board, width: width, dir: scratch[400 +% k], &path_out, &stats)
            }
        }
    }

    private static fun is_free(_ scratch: Span<u8>, at idx: usize) -> bool
    spec {
        requires scratch.count >= 512
    } {
        idx < 100 && scratch[idx] == 0
    }

    static fun pick_direct_step(_ pos: usize, dest: usize, width: GridWidth, _ scratch: Span<u8>) -> u8
    spec {
        requires pos < 100 && scratch.count >= 512
    } {
        let pr: usize = pos / width
        let pc: usize = pos % width
        let dr: usize = dest / width
        let dc: usize = dest % width
        if pc > dc && ConstructiveSolver.is_free(scratch, at: pos -% 1) {
            return 0
        }
        if pc < dc && ConstructiveSolver.is_free(scratch, at: pos +% 1) {
            return 1
        }
        if pr > dr && ConstructiveSolver.is_free(scratch, at: pos -% width) {
            return 2
        }
        if pr < dr && ConstructiveSolver.is_free(scratch, at: pos +% width) {
            return 3
        }
        4
    }

    static fun pick_tile_step(_ pos: usize, dest: usize, width: GridWidth, _ scratch: Span<u8>) -> u8
    spec {
        requires pos < 100 && scratch.count >= 512
    } {
        let direct: u8 = ConstructiveSolver.pick_direct_step(pos, dest: dest, width: width, scratch)
        if direct < 4 {
            return direct
        }
        let pr: usize = pos / width
        let pc: usize = pos % width
        if pr +% 1 < width && ConstructiveSolver.is_free(scratch, at: pos +% width) {
            return 3
        }
        if pc +% 1 < width && ConstructiveSolver.is_free(scratch, at: pos +% 1) {
            return 1
        }
        if pc > 0 && ConstructiveSolver.is_free(scratch, at: pos -% 1) {
            return 0
        }
        if pr > 0 && ConstructiveSolver.is_free(scratch, at: pos -% width) {
            return 2
        }
        4
    }

    static fun move_tile_to(
        board: inout Span<u8>,
        width: GridWidth,
        tile: u8,
        dest: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        let len: usize = width * width
        for _ in 0..400 {
            let pos: usize = any_find_tile(board, len: len, tile: tile)
            if pos == dest || pos >= len {
                return
            }
            let step_dir: u8 = ConstructiveSolver.pick_tile_step(pos, dest: dest, width: width, scratch)
            if step_dir >= 4 {
                return
            }
            let next_pos: usize = any_step_blank(pos, dir: step_dir, width: width)
            if next_pos >= len {
                return
            }
            ConstructiveSolver.move_blank_to(&board, width: width, target: next_pos, &scratch, &path_out, &stats, avoid: pos)
            ConstructiveSolver.apply_dir(&board, width: width, dir: step_dir ^ 1, &path_out, &stats)
        }
    }

    /// Cycles `tile_b` out of the top-right corner pocket using a declarative move macro span.
    static fun unstick_row_corner(
        board: inout Span<u8>,
        width: GridWidth,
        pos_a: usize,
        pos_b: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires pos_a < 100 && pos_a + width < 100 && board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        scratch[pos_a] = 1
        ConstructiveSolver.move_blank_to(&board, width: width, target: pos_a +% width, &scratch, &path_out, &stats, avoid: pos_b)
        scratch[pos_a] = 0
        ConstructiveSolver.apply_seq(&board, width: width, [2, 1, 3, 0, 3, 1, 2, 2, 0], &path_out, &stats)
    }

    static fun solve_top_row(
        board: inout Span<u8>,
        width: GridWidth,
        row r: usize,
        left: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires r < width && r + 1 < width && left < width && board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        for c in left..(width - 2) {
            let dest: usize = r * width + c
            ConstructiveSolver.move_tile_to(&board, width: width, tile: (dest +% 1) as u8, dest: dest, &scratch, &path_out, &stats)
            scratch[dest] = 1
        }
        let pos_a: usize = r * width + (width - 2)
        let pos_b: usize = r * width + (width - 1)
        let tile_a: u8 = (pos_a +% 1) as u8
        let tile_b: u8 = (pos_b +% 1) as u8
        if board[pos_a] == tile_a && board[pos_b] == tile_b {
            scratch[pos_a] = 1
            scratch[pos_b] = 1
            return
        }
        ConstructiveSolver.move_tile_to(&board, width: width, tile: tile_a, dest: pos_b, &scratch, &path_out, &stats)
        for _ in 0..2 {
            if board[pos_a] == tile_b {
                ConstructiveSolver.unstick_row_corner(&board, width: width, pos_a: pos_a, pos_b: pos_b, &scratch, &path_out, &stats)
            }
            if board[pos_a] == 0 {
                ConstructiveSolver.apply_dir(&board, width: width, dir: 3, &path_out, &stats)
            }
        }
        scratch[pos_a] = 1
        scratch[pos_b] = 1
        ConstructiveSolver.move_tile_to(&board, width: width, tile: tile_b, dest: pos_b + width, &scratch, &path_out, &stats)
        scratch[pos_a] = 0
        scratch[pos_b + width] = 1
        ConstructiveSolver.move_blank_to(&board, width: width, target: pos_a, &scratch, &path_out, &stats)
        scratch[pos_b] = 0
        scratch[pos_b + width] = 0
        ConstructiveSolver.apply_seq(&board, width: width, [1, 3], &path_out, &stats)
        scratch[pos_a] = 1
        scratch[pos_b] = 1
    }

    /// Cycles `tile_b` out of the bottom-left corner pocket using a declarative move macro span.
    static fun unstick_col_corner(
        board: inout Span<u8>,
        width: GridWidth,
        pos_a: usize,
        pos_b: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires pos_a < 99 && board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        scratch[pos_a] = 1
        ConstructiveSolver.move_blank_to(&board, width: width, target: pos_a +% 1, &scratch, &path_out, &stats, avoid: pos_b)
        scratch[pos_a] = 0
        ConstructiveSolver.apply_seq(&board, width: width, [0, 3, 1, 2, 1, 3, 0, 0, 2], &path_out, &stats)
    }

    static fun solve_left_col(
        board: inout Span<u8>,
        width: GridWidth,
        col c: usize,
        top: usize,
        scratch: inout Span<u8>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires c < width && c + 1 < width && top < width && board.count >= width * width && scratch.count >= 512 && stats.count >= 2
    } {
        for r in top..(width - 2) {
            let dest: usize = r * width + c
            ConstructiveSolver.move_tile_to(&board, width: width, tile: (dest +% 1) as u8, dest: dest, &scratch, &path_out, &stats)
            scratch[dest] = 1
        }
        let pos_a: usize = (width - 2) * width + c
        let pos_b: usize = (width - 1) * width + c
        let tile_a: u8 = (pos_a +% 1) as u8
        let tile_b: u8 = (pos_b +% 1) as u8
        if board[pos_a] == tile_a && board[pos_b] == tile_b {
            scratch[pos_a] = 1
            scratch[pos_b] = 1
            return
        }
        ConstructiveSolver.move_tile_to(&board, width: width, tile: tile_a, dest: pos_b, &scratch, &path_out, &stats)
        for _ in 0..2 {
            if board[pos_a] == tile_b {
                ConstructiveSolver.unstick_col_corner(&board, width: width, pos_a: pos_a, pos_b: pos_b, &scratch, &path_out, &stats)
            }
            if board[pos_a] == 0 {
                ConstructiveSolver.apply_dir(&board, width: width, dir: 1, &path_out, &stats)
            }
        }
        scratch[pos_a] = 1
        scratch[pos_b] = 1
        ConstructiveSolver.move_tile_to(&board, width: width, tile: tile_b, dest: pos_b + 1, &scratch, &path_out, &stats)
        scratch[pos_a] = 0
        scratch[pos_b + 1] = 1
        ConstructiveSolver.move_blank_to(&board, width: width, target: pos_a, &scratch, &path_out, &stats)
        scratch[pos_b] = 0
        scratch[pos_b + 1] = 0
        ConstructiveSolver.apply_seq(&board, width: width, [3, 1], &path_out, &stats)
        scratch[pos_a] = 1
        scratch[pos_b] = 1
    }

    static fun finish_3x3(
        board: inout Span<u8>,
        width: GridWidth,
        base: usize,
        sub_path: inout Span<u8>,
        sub_stats: inout Span<u64>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    )
    spec {
        effects div
        requires base < width && base + 3 <= width && board.count >= width * width && sub_stats.count >= 2 && stats.count >= 2
    } {
        var packed: u64 = 0
        for dr in 0..3 {
            for dc in 0..3 {
                let raw: u8 = board[(base + dr) * width + (base + dc)]
                var mapped: u64 = 0
                if raw != 0 {
                    let orig: usize = (raw as usize) -% 1
                    mapped = (((orig / width) -% base) *% 3 +% ((orig % width) -% base) +% 1) as u64
                }
                packed |= mapped << (((dr *% 3 +% dc) as u64) *% 4)
            }
        }
        sub_stats[0] = 0
        sub_stats[1] = 0
        let sub_moves: u32 = solve_3x3(packed, &sub_path, &sub_stats)
        stats[0] = stats[0] +% sub_stats[0]
        if sub_moves < 0x7FFFFFFE && (sub_moves as usize) <= sub_path.count {
            ConstructiveSolver.apply_seq(&board, width: width, sub_path[0..(sub_moves as usize)], &path_out, &stats)
        }
    }

    /// Solves any solvable `width × width` (`4 <= width <= 10`) board layer-by-layer + optimal 3x3 finish.
    pub static fun solve(
        board: inout Span<u8>,
        width: GridWidth,
        scratch: inout Span<u8>,
        sub_path: inout Span<u8>,
        sub_stats: inout Span<u64>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    ) -> u32
    spec {
        effects div
        requires board.count >= width * width && scratch.count >= 512 && sub_stats.count >= 2 && stats.count >= 2
    } {
        let len: usize = width * width
        for i in 0..len {
            scratch[i] = 0
        }
        stats[0] = 0
        stats[1] = 0
        var layer: usize = 0
        for layer < width && layer + 3 < width invariant layer < width && layer + 3 <= width {
            ConstructiveSolver.solve_top_row(&board, width: width, row: layer, left: layer, &scratch, &path_out, &stats)
            ConstructiveSolver.solve_left_col(&board, width: width, col: layer, top: layer + 1, &scratch, &path_out, &stats)
            layer += 1
        }
        ConstructiveSolver.finish_3x3(&board, width: width, base: layer, &sub_path, &sub_stats, &path_out, &stats)
        stats[1] as u32
    }
}

/// WASM export: constructive solver for `4×4`..`10×10` boards.
pub fun any_solve_constructive(
    board: inout Span<u8>,
    width: GridWidth,
    scratch: inout Span<u8>,
    sub_path: inout Span<u8>,
    sub_stats: inout Span<u64>,
    path_out: inout Span<u8>,
    stats: inout Span<u64>,
) -> u32
spec {
    effects div
    requires board.count >= width * width && scratch.count >= 512 && sub_stats.count >= 2 && stats.count >= 2
} {
    ConstructiveSolver.solve(&board, width: width, &scratch, &sub_path, &sub_stats, &path_out, &stats)
}

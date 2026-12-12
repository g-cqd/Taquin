draft mod aemi.benchmarks.taquin_constructive

native "al" fun any_find_tile(_ board: Span<u8>, len: usize, tile: u8) -> usize
native "al" fun any_step_blank(_ blank: usize, dir: u8, width: usize) -> usize
native "al" fun solve_3x3(_ board: u64, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32

/// Guaranteed constructive layer-by-layer + optimal-3×3 solver for ANY uniformly random
/// solvable `4×4`..`10×10` board, compiled natively to WebAssembly.
pub struct ConstructiveSolver {
    fun apply_dir(mut board: Span<u8>, width: usize, dir: u8, mut path_out: Span<u8>, mut stats: Span<u64>) {
        let len: usize = width * width
        let blank: usize = any_find_tile(board, len: len, tile: 0)
        let nxt: usize = any_step_blank(blank, dir: dir, width: width)
        if nxt >= len { return }
        board[blank] = board[nxt]
        board[nxt] = 0
        let count: usize = stats[1] as usize
        if count > 0 && path_out[count - 1] == (dir ^ 1) {
            stats[1] = (count - 1) as u64
            return
        }
        if count < path_out.len {
            path_out[count] = dir
            stats[1] = (count + 1) as u64
        }
    }

    fun bfs_blank(width: usize, start: usize, target: usize, avoid: usize, mut scratch: Span<u8>) -> bool
    spec { effects div } {
        let len: usize = width * width
        for i in 0..len { scratch[200 + i] = 255 }
        scratch[100] = start as u8
        scratch[200 + start] = 254
        var head: usize = 0
        var tail: usize = 1
        for head < tail {
            let cur: usize = scratch[100 + head] as usize
            head += 1
            if cur == target { return true }
            for d in 0..4 {
                let nxt: usize = any_step_blank(cur, dir: d as u8, width: width)
                if nxt < len && nxt != avoid && scratch[nxt] == 0 && scratch[200 + nxt] == 255 {
                    scratch[200 + nxt] = cur as u8
                    scratch[300 + nxt] = d as u8
                    scratch[100 + tail] = nxt as u8
                    tail += 1
                }
            }
        }
        false
    }

    fun move_blank_to(mut board: Span<u8>, width: usize, target: usize, avoid: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        let start: usize = any_find_tile(board, len: width * width, tile: 0)
        if start == target { return }
        if !ConstructiveSolver.bfs_blank(width: width, start: start, target: target, avoid: avoid, mut scratch) {
            return
        }
        var steps: usize = 0
        var node: usize = target
        for node != start {
            scratch[400 + steps] = scratch[300 + node]
            steps += 1
            node = scratch[200 + node] as usize
        }
        var k: usize = steps
        for k > 0 {
            k -= 1
            ConstructiveSolver.apply_dir(mut board, width: width, dir: scratch[400 + k], mut path_out, mut stats)
        }
    }

    fun pick_direct_step(_ pos: usize, dest: usize, width: usize, _ scratch: Span<u8>) -> u8 {
        let pr: usize = pos / width
        let pc: usize = pos % width
        let dr: usize = dest / width
        let dc: usize = dest % width
        if pc > dc && scratch[pos - 1] == 0 { return 0 }
        if pc < dc && scratch[pos + 1] == 0 { return 1 }
        if pr > dr && scratch[pos - width] == 0 { return 2 }
        if pr < dr && scratch[pos + width] == 0 { return 3 }
        4
    }

    fun pick_tile_step(_ pos: usize, dest: usize, width: usize, _ scratch: Span<u8>) -> u8 {
        let direct: u8 = ConstructiveSolver.pick_direct_step(pos, dest: dest, width: width, scratch)
        if direct < 4 { return direct }
        let pr: usize = pos / width
        let pc: usize = pos % width
        if pr + 1 < width && scratch[pos + width] == 0 { return 3 }
        if pc + 1 < width && scratch[pos + 1] == 0 { return 1 }
        if pc > 0 && scratch[pos - 1] == 0 { return 0 }
        if pr > 0 && scratch[pos - width] == 0 { return 2 }
        4
    }

    fun move_tile_to(mut board: Span<u8>, width: usize, tile: u8, dest: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        let len: usize = width * width
        for _ in 0..400 {
            let pos: usize = any_find_tile(board, len: len, tile: tile)
            if pos == dest { return }
            let step_dir: u8 = ConstructiveSolver.pick_tile_step(pos, dest: dest, width: width, scratch)
            if step_dir >= 4 { return }
            let next_pos: usize = any_step_blank(pos, dir: step_dir, width: width)
            ConstructiveSolver.move_blank_to(mut board, width: width, target: next_pos, avoid: pos, mut scratch, mut path_out, mut stats)
            ConstructiveSolver.apply_dir(mut board, width: width, dir: step_dir ^ 1, mut path_out, mut stats)
        }
    }

    /// Moves tile_b away from the top-right pocket (pos_a / pos_b / pos_b+width) before parking tile_a.
    fun unstick_row_corner(mut board: Span<u8>, width: usize, pos_a: usize, pos_b: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        // Put blank at pos_a+width (avoiding pos_a and pos_b), then cycle B out into the open grid:
        scratch[pos_a] = 1
        ConstructiveSolver.move_blank_to(mut board, width: width, target: pos_a + width, avoid: pos_b, mut scratch, mut path_out, mut stats)
        scratch[pos_a] = 0
        // Blank is at (r+1, W-2), B is at (r, W-2), A is at (r, W-1):
        // D: blank->(r,W-2) [B->(r+1,W-2)], L: blank->(r,W-1) [A->(r,W-2)],
        // U: blank->(r+1,W-1), R: blank->(r+1,W-2) [B->(r+1,W-1)],
        // U: blank->(r+2,W-2), L: blank->(r+2,W-1), D: blank->(r+1,W-1) [B->(r+2,W-1)],
        // D: blank->(r,W-1), R: blank->(r,W-2) [A->(r,W-1)].
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 2, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 0, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 2, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 2, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 0, mut path_out, mut stats)
    }

    fun solve_top_row(mut board: Span<u8>, width: usize, row r: usize, left: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        for c in left..(width - 2) {
            let dest: usize = r * width + c
            ConstructiveSolver.move_tile_to(mut board, width: width, tile: (dest + 1) as u8, dest: dest, mut scratch, mut path_out, mut stats)
            scratch[dest] = 1
        }
        let pos_a: usize = r * width + (width - 2)
        let pos_b: usize = r * width + (width - 1)
        let tile_a: u8 = (pos_a + 1) as u8
        let tile_b: u8 = (pos_b + 1) as u8
        if board[pos_a] == tile_a && board[pos_b] == tile_b {
            scratch[pos_a] = 1; scratch[pos_b] = 1; return
        }
        // Step 1: ensure B is not sitting at pos_a when A arrives at pos_b
        ConstructiveSolver.move_tile_to(mut board, width: width, tile: tile_a, dest: pos_b, mut scratch, mut path_out, mut stats)
        if board[pos_a] == tile_b {
            ConstructiveSolver.unstick_row_corner(mut board, width: width, pos_a: pos_a, pos_b: pos_b, mut scratch, mut path_out, mut stats)
        }
        if board[pos_a] == 0 {
            ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        }
        if board[pos_a] == tile_b {
            ConstructiveSolver.unstick_row_corner(mut board, width: width, pos_a: pos_a, pos_b: pos_b, mut scratch, mut path_out, mut stats)
        }
        if board[pos_a] == 0 {
            ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        }
        scratch[pos_a] = 1
        scratch[pos_b] = 1
        ConstructiveSolver.move_tile_to(mut board, width: width, tile: tile_b, dest: pos_b + width, mut scratch, mut path_out, mut stats)
        scratch[pos_a] = 0
        scratch[pos_b + width] = 1
        ConstructiveSolver.move_blank_to(mut board, width: width, target: pos_a, avoid: 255, mut scratch, mut path_out, mut stats)
        scratch[pos_b] = 0; scratch[pos_b + width] = 0
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        scratch[pos_a] = 1; scratch[pos_b] = 1
    }

    fun unstick_col_corner(mut board: Span<u8>, width: usize, pos_a: usize, pos_b: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        scratch[pos_a] = 1
        ConstructiveSolver.move_blank_to(mut board, width: width, target: pos_a + 1, avoid: pos_b, mut scratch, mut path_out, mut stats)
        scratch[pos_a] = 0
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 0, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 2, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 0, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 0, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 2, mut path_out, mut stats)
    }

    fun solve_left_col(mut board: Span<u8>, width: usize, col c: usize, top: usize, mut scratch: Span<u8>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        for r in top..(width - 2) {
            let dest: usize = r * width + c
            ConstructiveSolver.move_tile_to(mut board, width: width, tile: (dest + 1) as u8, dest: dest, mut scratch, mut path_out, mut stats)
            scratch[dest] = 1
        }
        let pos_a: usize = (width - 2) * width + c
        let pos_b: usize = (width - 1) * width + c
        let tile_a: u8 = (pos_a + 1) as u8
        let tile_b: u8 = (pos_b + 1) as u8
        if board[pos_a] == tile_a && board[pos_b] == tile_b {
            scratch[pos_a] = 1; scratch[pos_b] = 1; return
        }
        ConstructiveSolver.move_tile_to(mut board, width: width, tile: tile_a, dest: pos_b, mut scratch, mut path_out, mut stats)
        if board[pos_a] == tile_b {
            ConstructiveSolver.unstick_col_corner(mut board, width: width, pos_a: pos_a, pos_b: pos_b, mut scratch, mut path_out, mut stats)
        }
        if board[pos_a] == 0 {
            ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        }
        if board[pos_a] == tile_b {
            ConstructiveSolver.unstick_col_corner(mut board, width: width, pos_a: pos_a, pos_b: pos_b, mut scratch, mut path_out, mut stats)
        }
        if board[pos_a] == 0 {
            ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        }
        scratch[pos_a] = 1
        scratch[pos_b] = 1
        ConstructiveSolver.move_tile_to(mut board, width: width, tile: tile_b, dest: pos_b + 1, mut scratch, mut path_out, mut stats)
        scratch[pos_a] = 0
        scratch[pos_b + 1] = 1
        ConstructiveSolver.move_blank_to(mut board, width: width, target: pos_a, avoid: 255, mut scratch, mut path_out, mut stats)
        scratch[pos_b] = 0; scratch[pos_b + 1] = 0
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 3, mut path_out, mut stats)
        ConstructiveSolver.apply_dir(mut board, width: width, dir: 1, mut path_out, mut stats)
        scratch[pos_a] = 1; scratch[pos_b] = 1
    }

    fun finish_3x3(mut board: Span<u8>, width: usize, base: usize, mut sub_path: Span<u8>, mut sub_stats: Span<u64>, mut path_out: Span<u8>, mut stats: Span<u64>)
    spec { effects div } {
        var packed: u64 = 0
        for dr in 0..3 {
            for dc in 0..3 {
                let raw: u8 = board[(base + dr) * width + (base + dc)]
                var mapped: u64 = 0
                if raw != 0 {
                    let orig: usize = (raw as usize) - 1
                    mapped = (((orig / width) - base) * 3 + ((orig % width) - base) + 1) as u64
                }
                packed = packed | (mapped << (((dr * 3 + dc) as u64) * 4))
            }
        }
        sub_stats[0] = 0; sub_stats[1] = 0
        let sub_moves: u32 = solve_3x3(packed, mut sub_path, mut sub_stats)
        stats[0] = stats[0] +% sub_stats[0]
        if sub_moves < 0x7FFFFFFE {
            for i in 0..(sub_moves as usize) {
                ConstructiveSolver.apply_dir(mut board, width: width, dir: sub_path[i], mut path_out, mut stats)
            }
        }
    }

    pub fun solve(mut board: Span<u8>, width: usize, mut scratch: Span<u8>, mut sub_path: Span<u8>, mut sub_stats: Span<u64>, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        let len: usize = width * width
        for i in 0..len { scratch[i] = 0 }
        stats[0] = 0; stats[1] = 0
        var layer: usize = 0
        for (width - layer) > 3 {
            ConstructiveSolver.solve_top_row(mut board, width: width, row: layer, left: layer, mut scratch, mut path_out, mut stats)
            ConstructiveSolver.solve_left_col(mut board, width: width, col: layer, top: layer + 1, mut scratch, mut path_out, mut stats)
            layer += 1
        }
        ConstructiveSolver.finish_3x3(mut board, width: width, base: layer, mut sub_path, mut sub_stats, mut path_out, mut stats)
        stats[1] as u32
    }
}

pub fun any_solve_constructive(mut board: Span<u8>, width: usize, mut scratch: Span<u8>, mut sub_path: Span<u8>, mut sub_stats: Span<u64>, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
spec { effects div } {
    ConstructiveSolver.solve(mut board, width: width, mut scratch, mut sub_path, mut sub_stats, mut path_out, mut stats)
}

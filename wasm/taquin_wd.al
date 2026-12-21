// style:disable:file lint naming_convention, file_length, function_body_length, cyclomatic_complexity -- WASM C-ABI export names match docs/taquin-wasm.js
safe mod aemi.benchmarks.taquin_wd

native "al" fun SplitMix64__step(_ state: u64) -> u64
native "al" fun SplitMix64__mix(_ state: u64) -> u64
native "al" fun Taquin__Width4__get_tile(_ board: u64, at pos: usize) -> u8
native "al" fun Taquin__Width4__swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
native "al" fun Taquin__Width4__slide_blank(_ board: u64, blank: usize, next: usize) -> u64
native "al" fun Taquin__Width4__find_blank(_ board: u64) -> usize
native "al" fun Taquin__Width4__step_blank(_ blank: usize, dir: u8) -> usize

/// 64-bit register-packed IDA*+WD+LC state with overloaded `init(...)` constructor & zero-cost field accessors.
struct WdState {
    let bits: u64

    init(
        blank: usize,
        wd_r: u16,
        wd_c: u16,
        md_x: u32,
        md_y: u32,
        lc_r2: u32,
        lc_c2: u32,
        g: u32 = 0,
        last_dir: u8 = 4,
    ) {
        let lo: u64 = ((wd_r as u64) & 32767) | (((wd_c as u64) & 32767) << 15) | (((blank as u64) & 15) << 30)
        let mid: u64 = (((md_x as u64) & 63) << 34)
        | (((md_y as u64) & 63) << 40)
        | (((lc_r2 as u64) & 15) << 46)
        | (((lc_c2 as u64) & 15) << 50)
        Self(bits: lo | mid | (((g as u64) & 127) << 54) | (((last_dir as u64) & 7) << 61))
    }

    private static fun pack(
        blank: usize,
        wd_r: u16,
        wd_c: u16,
        md_x: u32,
        md_y: u32,
        lc_r2: u32,
        lc_c2: u32,
        g: u32 = 0,
        last_dir: u8 = 4,
    ) -> u64 {
        WdState(
            blank: blank,
            wd_r: wd_r,
            wd_c: wd_c,
            md_x: md_x,
            md_y: md_y,
            lc_r2: lc_r2,
            lc_c2: lc_c2,
            g: g,
            last_dir: last_dir,
        ).bits
    }

    private static fun wd_r(_ s: u64) -> usize {
        (s & 32767) as usize
    }
    private static fun wd_c(_ s: u64) -> usize {
        ((s >> 15) & 32767) as usize
    }
    private static fun blank(_ s: u64) -> usize {
        ((s >> 30) & 15) as usize
    }
    private static fun md_x(_ s: u64) -> u32 {
        ((s >> 34) & 63) as u32
    }
    private static fun md_y(_ s: u64) -> u32 {
        ((s >> 40) & 63) as u32
    }
    private static fun lc_r2(_ s: u64) -> u32 {
        ((s >> 46) & 15) as u32
    }
    private static fun lc_c2(_ s: u64) -> u32 {
        ((s >> 50) & 15) as u32
    }
    private static fun g(_ s: u64) -> u32 {
        ((s >> 54) & 127) as u32
    }
    private static fun last_dir(_ s: u64) -> u8 {
        ((s >> 61) & 7) as u8
    }
}

struct WdRng {
    var state: u64

    init(_ seed: u64) {
        Self(state: seed)
    }

    private mutating fun next_bounded(_ limit: u64) -> usize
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

/// 24,964-state Walking Distance + Incremental Linear Conflict IDA* optimal 4×4 solver.
pub struct WalkingDistance {
    /// Goal row/column histogram key (`0x3000040000400004`).
    pub static fun goal_state() -> u64 {
        0x3000040000400004
    }

    private static fun abs_diff(_ a: u32, _ b: u32) -> u32 {
        a >= b ? (a -% b) : (b -% a)
    }

    private static fun hash_slot(_ key: u64) -> usize {
        (SplitMix64__mix(key) & 65535) as usize
    }

    private static fun intern_state(
        _ key: u64,
        dist: u8,
        ht_keys: inout Span<u64>,
        ht_ids: inout Span<u16>,
        queue: inout Span<u64>,
        wd_dist: inout Span<u8>,
        count_buf: inout Span<u64>,
    ) -> u16
    spec {
        effects div
        requires ht_keys.count >= 65536 && ht_ids.count >= 65536 && queue.count >= 25000 && wd_dist.count >= 25000 && count_buf.count >= 1
    } {
        var slot: usize = WalkingDistance.hash_slot(key)
        for true invariant slot < 65536 {
            let existing: u64 = ht_keys[slot]
            if existing == key {
                return ht_ids[slot]
            }
            if existing == 0 {
                let id: usize = count_buf[0] as usize
                if id >= 25000 {
                    return 0
                }
                ht_keys[slot] = key
                ht_ids[slot] = id as u16
                queue[id] = key
                wd_dist[id] = dist
                count_buf[0] = (id +% 1) as u64
                return id as u16
            }
            slot = (slot +% 1) & 65535
        }
        0
    }

    private static fun blank_row_of(_ state: u64) -> usize {
        for r in 0..4 {
            let rb: u64 = (state >> (((r as u64) & 3) << 4)) & 0xFFFF
            let s: u64 = (rb & 15) +% ((rb >> 4) & 15) +% ((rb >> 8) & 15) +% ((rb >> 12) & 15)
            if s == 3 {
                return r
            }
        }
        3
    }

    private static fun expand_wd_state(
        cur_id: usize,
        ht_keys: inout Span<u64>,
        ht_ids: inout Span<u16>,
        queue: inout Span<u64>,
        wd_dist: inout Span<u8>,
        wd_link: inout Span<u16>,
        count_buf: inout Span<u64>,
    )
    spec {
        effects div
        requires cur_id < 25000 && ht_keys.count >= 65536 && ht_ids.count >= 65536 && queue.count >= 25000 && wd_dist.count >= 25000 && wd_link.count >= 200000 && count_buf.count >= 1
    } {
        let state: u64 = queue[cur_id]
        let next_dist: u8 = wd_dist[cur_id] +% 1
        let br: usize = WalkingDistance.blank_row_of(state)
        let base: usize = cur_id << 3
        for k in 0..8 {
            wd_link[base +% k] = 65535
        }
        if br > 0 {
            let src_r: usize = br -% 1
            for g in 0..4 {
                let src_sh: u64 = (((src_r << 2) +% g) as u64) << 2
                if ((state >> src_sh) & 15) > 0 {
                    let dst_sh: u64 = (((br << 2) +% g) as u64) << 2
                    let nxt: u64 = (state -% (1 << src_sh)) +% (1 << dst_sh)
                    wd_link[base +% g] = WalkingDistance.intern_state(
                        nxt,
                        dist: next_dist,
                        &ht_keys,
                        &ht_ids,
                        &queue,
                        &wd_dist,
                        &count_buf,
                    )
                }
            }
        }
        if br < 3 {
            let src_r: usize = br +% 1
            for g in 0..4 {
                let src_sh: u64 = (((src_r << 2) +% g) as u64) << 2
                if ((state >> src_sh) & 15) > 0 {
                    let dst_sh: u64 = (((br << 2) +% g) as u64) << 2
                    let nxt: u64 = (state -% (1 << src_sh)) +% (1 << dst_sh)
                    wd_link[base +% 4 +% g] = WalkingDistance.intern_state(
                        nxt,
                        dist: next_dist,
                        &ht_keys,
                        &ht_ids,
                        &queue,
                        &wd_dist,
                        &count_buf,
                    )
                }
            }
        }
    }

    /// Builds the 24,964-state Walking Distance BFS table and transition links in linear memory.
    pub static fun init_tables(
        ht_keys: inout Span<u64>,
        ht_ids: inout Span<u16>,
        queue: inout Span<u64>,
        wd_dist: inout Span<u8>,
        wd_link: inout Span<u16>,
        count_buf: inout Span<u64>,
    ) -> u32
    spec {
        effects div
        requires ht_keys.count >= 65536 && ht_ids.count >= 65536 && queue.count >= 25000 && wd_dist.count >= 25000 && wd_link.count >= 200000 && count_buf.count >= 1
    } {
        for i in 0..65536 {
            ht_keys[i] = 0
        }
        count_buf[0] = 0
        let _ = WalkingDistance.intern_state(
            WalkingDistance.goal_state(),
            dist: 0,
            &ht_keys,
            &ht_ids,
            &queue,
            &wd_dist,
            &count_buf,
        )
        var head: usize = 0
        for head < (count_buf[0] as usize) {
            if head >= 25000 {
                break
            }
            WalkingDistance.expand_wd_state(
                cur_id: head,
                &ht_keys,
                &ht_ids,
                &queue,
                &wd_dist,
                &wd_link,
                &count_buf,
            )
            head = head +% 1
        }
        count_buf[0] as u32
    }

    private static fun lookup_id(_ key: u64, _ ht_keys: Span<u64>, _ ht_ids: Span<u16>) -> u16
    spec {
        effects div
        requires ht_keys.count >= 65536 && ht_ids.count >= 65536
        ensures result < 25000
    } {
        var slot: usize = WalkingDistance.hash_slot(key)
        for true invariant slot < 65536 {
            let existing: u64 = ht_keys[slot]
            if existing == key {
                let id: u16 = ht_ids[slot]
                return id < 25000 ? id : 0
            }
            if existing == 0 {
                return 0
            }
            slot = (slot +% 1) & 65535
        }
        0
    }

    private static fun row_histogram(_ board: u64) -> u64 {
        var h: u64 = 0
        for pos in 0..16 {
            let t: u8 = ((board >> ((pos as u64) << 2)) & 15) as u8
            if t != 0 {
                let r: usize = pos >> 2
                let gr: usize = ((t as usize) -% 1) >> 2
                let sh: u64 = (((r << 2) +% gr) as u64) << 2
                h = h +% (1 << sh)
            }
        }
        h
    }

    private static fun col_histogram(_ board: u64) -> u64 {
        var h: u64 = 0
        for pos in 0..16 {
            let t: u8 = ((board >> ((pos as u64) << 2)) & 15) as u8
            if t != 0 {
                let c: usize = pos & 3
                let gc: usize = ((t as usize) -% 1) & 3
                let sh: u64 = (((c << 2) +% gc) as u64) << 2
                h = h +% (1 << sh)
            }
        }
        h
    }

    private static fun md_x_total(_ board: u64) -> u32 {
        var total: u32 = 0
        for pos in 0..16 {
            let t: u8 = ((board >> ((pos as u64) << 2)) & 15) as u8
            if t != 0 {
                let gx: u32 = ((t as u32) -% 1) & 3
                total = total +% WalkingDistance.abs_diff((pos & 3) as u32, gx)
            }
        }
        total
    }

    private static fun md_y_total(_ board: u64) -> u32 {
        var total: u32 = 0
        for pos in 0..16 {
            let t: u8 = ((board >> ((pos as u64) << 2)) & 15) as u8
            if t != 0 {
                let gy: u32 = ((t as u32) -% 1) >> 2
                total = total +% WalkingDistance.abs_diff((pos >> 2) as u32, gy)
            }
        }
        total
    }

    /// Exact single-row conflict count / 2 (0..3) in 4 tile reads (zero outer loop!).
    private static fun row_lc2(_ board: u64, row r: usize) -> u32 {
        let row_bits: u64 = board >> (((r as u64) & 3) << 4)
        var max_g: u32 = 0
        var c: u32 = 0
        for col in 0..4 {
            let t: u32 = ((row_bits >> ((col as u64) << 2)) & 15) as u32
            if t != 0 && ((t -% 1) >> 2) == (r as u32) {
                let g: u32 = ((t -% 1) & 3) +% 1
                if g > max_g {
                    max_g = g
                } else {
                    c = c +% 1
                }
            }
        }
        c
    }

    /// Exact single-column conflict count / 2 (0..3) in 4 tile reads (zero outer loop!).
    private static fun col_lc2(_ board: u64, col: usize) -> u32 {
        let sh0: u64 = ((col as u64) & 3) << 2
        var max_g: u32 = 0
        var c: u32 = 0
        for r in 0..4 {
            let t: u32 = ((board >> (sh0 +% ((r as u64) << 4))) & 15) as u32
            if t != 0 && ((t -% 1) & 3) == (col as u32) {
                let g: u32 = ((t -% 1) >> 2) +% 1
                if g > max_g {
                    max_g = g
                } else {
                    c = c +% 1
                }
            }
        }
        c
    }

    private static fun total_lc_r2(_ board: u64) -> u32 {
        WalkingDistance.row_lc2(board, row: 0)
        +% WalkingDistance.row_lc2(board, row: 1)
        +% WalkingDistance.row_lc2(board, row: 2)
        +% WalkingDistance.row_lc2(board, row: 3)
    }

    private static fun total_lc_c2(_ board: u64) -> u32 {
        WalkingDistance.col_lc2(board, col: 0)
        +% WalkingDistance.col_lc2(board, col: 1)
        +% WalkingDistance.col_lc2(board, col: 2)
        +% WalkingDistance.col_lc2(board, col: 3)
    }

    private static fun ida_wd_dfs(
        _ board: u64,
        state: u64,
        bound: u32,
        max_nodes: u64,
        _ wd_dist: Span<u8>,
        _ wd_link: Span<u16>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    ) -> u32
    spec {
        effects div
        requires wd_dist.count >= 25000 && wd_link.count >= 200000 && path_out.count >= 128 && stats.count >= 2
    } {
        let nodes: u64 = stats[0] +% 1
        stats[0] = nodes
        if nodes > max_nodes {
            return 0x7FFFFFFE
        }

        let wd_r: usize = WdState.wd_r(state)
        let wd_c: usize = WdState.wd_c(state)
        if wd_r >= 25000 || wd_c >= 25000 {
            return 0x7FFFFFFF
        }
        let md_x: u32 = WdState.md_x(state)
        let md_y: u32 = WdState.md_y(state)
        let lc_r2: u32 = WdState.lc_r2(state)
        let lc_c2: u32 = WdState.lc_c2(state)
        let g: u32 = WdState.g(state)
        if (md_x +% md_y) == 0 {
            stats[1] = g as u64
            return 0
        }

        let blank: usize = WdState.blank(state)
        let last_dir: u8 = WdState.last_dir(state)
        let bx: usize = blank & 3
        let by: usize = blank >> 2
        let next_g: u32 = g +% 1
        let cur_wdr: u32 = wd_dist[wd_r] as u32
        let cur_wdc: u32 = wd_dist[wd_c] as u32
        let cur_vlc: u32 = md_y +% (lc_r2 << 1)
        let cur_hlc: u32 = md_x +% (lc_c2 << 1)
        let eff_v: u32 = cur_wdr > cur_vlc ? cur_wdr : cur_vlc
        let eff_h: u32 = cur_wdc > cur_hlc ? cur_wdc : cur_hlc
        var min_over: u32 = 0x7FFFFFFF

        // dir 0: Left (horizontal -> eff_v unchanged!)
        if bx > 0 && last_dir != 1 {
            let nxt: usize = blank -% 1
            let tile: u32 = ((board >> ((nxt as u64) << 2)) & 15) as u32
            let gc: u32 = (tile -% 1) & 3
            let n_wd_c: u16 = wd_link[(wd_c << 3) +% (gc as usize)]
            if (n_wd_c as usize) >= 25000 {
                return 0x7FFFFFFF
            }
            let n_wdc: u32 = wd_dist[n_wd_c as usize] as u32
            let f_wd: u32 = next_g +% eff_v +% n_wdc
            if f_wd > bound {
                stats[0] = stats[0] +% 1
                if f_wd < min_over {
                    min_over = f_wd
                }
            } else {
                let nb: u64 = Taquin__Width4__slide_blank(board, blank: blank, next: nxt)
                let n_md_x: u32 = (md_x -% WalkingDistance.abs_diff((bx -% 1) as u32, gc)) +% WalkingDistance.abs_diff(bx as u32, gc)
                let old_c: u32 = WalkingDistance.col_lc2(board, col: bx) +% WalkingDistance.col_lc2(board, col: bx -% 1)
                let new_c: u32 = WalkingDistance.col_lc2(nb, col: bx) +% WalkingDistance.col_lc2(nb, col: bx -% 1)
                let n_lc_c2: u32 = (lc_c2 -% old_c) +% new_c
                let n_hlc: u32 = n_md_x +% (n_lc_c2 << 1)
                let f_full: u32 = next_g +% eff_v +% (n_wdc > n_hlc ? n_wdc : n_hlc)
                if f_full > bound {
                    stats[0] = stats[0] +% 1
                    if f_full < min_over {
                        min_over = f_full
                    }
                } else {
                    let ns: u64 = WdState.pack(
                        blank: nxt,
                        wd_r: wd_r as u16,
                        wd_c: n_wd_c,
                        md_x: n_md_x,
                        md_y: md_y,
                        lc_r2: lc_r2,
                        lc_c2: n_lc_c2,
                        g: next_g,
                        last_dir: 0,
                    )
                    let t: u32 = WalkingDistance.ida_wd_dfs(
                        nb,
                        state: ns,
                        bound: bound,
                        max_nodes: max_nodes,
                        wd_dist,
                        wd_link,
                        &path_out,
                        &stats,
                    )
                    if t == 0 {
                        path_out[g as usize] = 0
                        return 0
                    }
                    if t == 0x7FFFFFFE {
                        return 0x7FFFFFFE
                    }
                    if t < min_over {
                        min_over = t
                    }
                }
            }
        }
        // dir 1: Right (horizontal -> eff_v unchanged!)
        if bx < 3 && last_dir != 0 {
            let nxt: usize = blank +% 1
            let tile: u32 = ((board >> ((nxt as u64) << 2)) & 15) as u32
            let gc: u32 = (tile -% 1) & 3
            let n_wd_c: u16 = wd_link[(wd_c << 3) +% 4 +% (gc as usize)]
            if (n_wd_c as usize) >= 25000 {
                return 0x7FFFFFFF
            }
            let n_wdc: u32 = wd_dist[n_wd_c as usize] as u32
            let f_wd: u32 = next_g +% eff_v +% n_wdc
            if f_wd > bound {
                stats[0] = stats[0] +% 1
                if f_wd < min_over {
                    min_over = f_wd
                }
            } else {
                let nb: u64 = Taquin__Width4__slide_blank(board, blank: blank, next: nxt)
                let n_md_x: u32 = (md_x -% WalkingDistance.abs_diff((bx +% 1) as u32, gc)) +% WalkingDistance.abs_diff(bx as u32, gc)
                let old_c: u32 = WalkingDistance.col_lc2(board, col: bx) +% WalkingDistance.col_lc2(board, col: bx +% 1)
                let new_c: u32 = WalkingDistance.col_lc2(nb, col: bx) +% WalkingDistance.col_lc2(nb, col: bx +% 1)
                let n_lc_c2: u32 = (lc_c2 -% old_c) +% new_c
                let n_hlc: u32 = n_md_x +% (n_lc_c2 << 1)
                let f_full: u32 = next_g +% eff_v +% (n_wdc > n_hlc ? n_wdc : n_hlc)
                if f_full > bound {
                    stats[0] = stats[0] +% 1
                    if f_full < min_over {
                        min_over = f_full
                    }
                } else {
                    let ns: u64 = WdState.pack(
                        blank: nxt,
                        wd_r: wd_r as u16,
                        wd_c: n_wd_c,
                        md_x: n_md_x,
                        md_y: md_y,
                        lc_r2: lc_r2,
                        lc_c2: n_lc_c2,
                        g: next_g,
                        last_dir: 1,
                    )
                    let t: u32 = WalkingDistance.ida_wd_dfs(
                        nb,
                        state: ns,
                        bound: bound,
                        max_nodes: max_nodes,
                        wd_dist,
                        wd_link,
                        &path_out,
                        &stats,
                    )
                    if t == 0 {
                        path_out[g as usize] = 1
                        return 0
                    }
                    if t == 0x7FFFFFFE {
                        return 0x7FFFFFFE
                    }
                    if t < min_over {
                        min_over = t
                    }
                }
            }
        }
        // dir 2: Up (vertical -> eff_h unchanged!)
        if by > 0 && last_dir != 3 {
            let nxt: usize = blank -% 4
            let tile: u32 = ((board >> ((nxt as u64) << 2)) & 15) as u32
            let gr: u32 = ((tile -% 1) >> 2) & 3
            let n_wd_r: u16 = wd_link[(wd_r << 3) +% (gr as usize)]
            if (n_wd_r as usize) >= 25000 {
                return 0x7FFFFFFF
            }
            let n_wdr: u32 = wd_dist[n_wd_r as usize] as u32
            let f_wd: u32 = next_g +% n_wdr +% eff_h
            if f_wd > bound {
                stats[0] = stats[0] +% 1
                if f_wd < min_over {
                    min_over = f_wd
                }
            } else {
                let nb: u64 = Taquin__Width4__slide_blank(board, blank: blank, next: nxt)
                let n_md_y: u32 = (md_y -% WalkingDistance.abs_diff((by -% 1) as u32, gr)) +% WalkingDistance.abs_diff(by as u32, gr)
                let old_r: u32 = WalkingDistance.row_lc2(board, row: by) +% WalkingDistance.row_lc2(board, row: by -% 1)
                let new_r: u32 = WalkingDistance.row_lc2(nb, row: by) +% WalkingDistance.row_lc2(nb, row: by -% 1)
                let n_lc_r2: u32 = (lc_r2 -% old_r) +% new_r
                let n_vlc: u32 = n_md_y +% (n_lc_r2 << 1)
                let f_full: u32 = next_g +% (n_wdr > n_vlc ? n_wdr : n_vlc) +% eff_h
                if f_full > bound {
                    stats[0] = stats[0] +% 1
                    if f_full < min_over {
                        min_over = f_full
                    }
                } else {
                    let ns: u64 = WdState.pack(
                        blank: nxt,
                        wd_r: n_wd_r,
                        wd_c: wd_c as u16,
                        md_x: md_x,
                        md_y: n_md_y,
                        lc_r2: n_lc_r2,
                        lc_c2: lc_c2,
                        g: next_g,
                        last_dir: 2,
                    )
                    let t: u32 = WalkingDistance.ida_wd_dfs(
                        nb,
                        state: ns,
                        bound: bound,
                        max_nodes: max_nodes,
                        wd_dist,
                        wd_link,
                        &path_out,
                        &stats,
                    )
                    if t == 0 {
                        path_out[g as usize] = 2
                        return 0
                    }
                    if t == 0x7FFFFFFE {
                        return 0x7FFFFFFE
                    }
                    if t < min_over {
                        min_over = t
                    }
                }
            }
        }
        // dir 3: Down (vertical -> eff_h unchanged!)
        if by < 3 && last_dir != 2 {
            let nxt: usize = blank +% 4
            let tile: u32 = ((board >> ((nxt as u64) << 2)) & 15) as u32
            let gr: u32 = ((tile -% 1) >> 2) & 3
            let n_wd_r: u16 = wd_link[(wd_r << 3) +% 4 +% (gr as usize)]
            if (n_wd_r as usize) >= 25000 {
                return 0x7FFFFFFF
            }
            let n_wdr: u32 = wd_dist[n_wd_r as usize] as u32
            let f_wd: u32 = next_g +% n_wdr +% eff_h
            if f_wd > bound {
                stats[0] = stats[0] +% 1
                if f_wd < min_over {
                    min_over = f_wd
                }
            } else {
                let nb: u64 = Taquin__Width4__slide_blank(board, blank: blank, next: nxt)
                let n_md_y: u32 = (md_y -% WalkingDistance.abs_diff((by +% 1) as u32, gr)) +% WalkingDistance.abs_diff(by as u32, gr)
                let old_r: u32 = WalkingDistance.row_lc2(board, row: by) +% WalkingDistance.row_lc2(board, row: by +% 1)
                let new_r: u32 = WalkingDistance.row_lc2(nb, row: by) +% WalkingDistance.row_lc2(nb, row: by +% 1)
                let n_lc_r2: u32 = (lc_r2 -% old_r) +% new_r
                let n_vlc: u32 = n_md_y +% (n_lc_r2 << 1)
                let f_full: u32 = next_g +% (n_wdr > n_vlc ? n_wdr : n_vlc) +% eff_h
                if f_full > bound {
                    stats[0] = stats[0] +% 1
                    if f_full < min_over {
                        min_over = f_full
                    }
                } else {
                    let ns: u64 = WdState.pack(
                        blank: nxt,
                        wd_r: n_wd_r,
                        wd_c: wd_c as u16,
                        md_x: md_x,
                        md_y: n_md_y,
                        lc_r2: n_lc_r2,
                        lc_c2: lc_c2,
                        g: next_g,
                        last_dir: 3,
                    )
                    let t: u32 = WalkingDistance.ida_wd_dfs(
                        nb,
                        state: ns,
                        bound: bound,
                        max_nodes: max_nodes,
                        wd_dist,
                        wd_link,
                        &path_out,
                        &stats,
                    )
                    if t == 0 {
                        path_out[g as usize] = 3
                        return 0
                    }
                    if t == 0x7FFFFFFE {
                        return 0x7FFFFFFE
                    }
                    if t < min_over {
                        min_over = t
                    }
                }
            }
        }
        min_over
    }

    /// Optimal 4×4 IDA* solver combining Walking Distance + incremental Linear Conflict.
    pub static fun solve_4x4_wd(
        _ board: u64,
        max_nodes: u64,
        _ ht_keys: Span<u64>,
        _ ht_ids: Span<u16>,
        _ wd_dist: Span<u8>,
        _ wd_link: Span<u16>,
        path_out: inout Span<u8>,
        stats: inout Span<u64>,
    ) -> u32
    spec {
        effects div
        requires ht_keys.count >= 65536 && ht_ids.count >= 65536 && wd_dist.count >= 25000 && wd_link.count >= 200000 && path_out.count >= 128 && stats.count >= 2
    } {
        let md_x: u32 = WalkingDistance.md_x_total(board)
        let md_y: u32 = WalkingDistance.md_y_total(board)
        if (md_x +% md_y) == 0 {
            stats[1] = 0
            return 0
        }
        let wd_r: u16 = WalkingDistance.lookup_id(WalkingDistance.row_histogram(board), ht_keys, ht_ids)
        let wd_c: u16 = WalkingDistance.lookup_id(WalkingDistance.col_histogram(board), ht_keys, ht_ids)
        let lc_r2: u32 = WalkingDistance.total_lc_r2(board)
        let lc_c2: u32 = WalkingDistance.total_lc_c2(board)
        let root_state: u64 = WdState.pack(
            blank: Taquin__Width4__find_blank(board),
            wd_r: wd_r,
            wd_c: wd_c,
            md_x: md_x,
            md_y: md_y,
            lc_r2: lc_r2,
            lc_c2: lc_c2,
            g: 0,
        )
        let wdr: u32 = wd_dist[wd_r as usize] as u32
        let wdc: u32 = wd_dist[wd_c as usize] as u32
        let v_lc: u32 = md_y +% (lc_r2 << 1)
        let h_lc: u32 = md_x +% (lc_c2 << 1)
        var bound: u32 = (wdr > v_lc ? wdr : v_lc) +% (wdc > h_lc ? wdc : h_lc)
        for true {
            let t: u32 = WalkingDistance.ida_wd_dfs(
                board,
                state: root_state,
                bound: bound,
                max_nodes: max_nodes,
                wd_dist,
                wd_link,
                &path_out,
                &stats,
            )
            if t == 0 {
                return stats[1] as u32
            }
            if t >= 0x7FFFFFFE {
                return t
            }
            bound = t
        }
        0x7FFFFFFF
    }

    /// Generates `out.count` uniformly solvable 4×4 packed boards via Lemire + O(1) parity bijection.
    pub static fun generate_4x4_fast(seed: u64, out: inout Span<u64>) -> u64
    spec { effects div } {
        var rng = WdRng(seed)
        var checksum: u64 = 0
        for idx in 0..out.count {
            var b: u64 = 0x0FEDCBA987654321
            var parity: u32 = 0
            var blank: usize = 15
            var rem: usize = 15
            for rem > 0 {
                let j: usize = rng.next_bounded((rem +% 1) as u64)
                if j != rem {
                    b = Taquin__Width4__swap_cells(b, rem, j)
                    parity ^= 1
                    if blank == rem {
                        blank = j
                    } else if blank == j {
                        blank = rem
                    }
                }
                rem = rem -% 1
            }
            let bdist: usize = (3 -% (blank >> 2)) +% (3 -% (blank & 3))
            if (parity ^ ((bdist & 1) as u32)) != 0 {
                let a: usize = blank == 0 ? 1 : 0
                let c: usize = (a +% 1) == blank ? (a +% 2) : (a +% 1)
                b = Taquin__Width4__swap_cells(b, a, c)
            }
            out[idx] = b
            checksum ^= b
        }
        checksum
    }
}

/// WASM export: initializes the 24,964-state Walking Distance tables.
pub fun wd_init(
    ht_keys: inout Span<u64>,
    ht_ids: inout Span<u16>,
    queue: inout Span<u64>,
    wd_dist: inout Span<u8>,
    wd_link: inout Span<u16>,
    count_buf: inout Span<u64>,
) -> u32
spec {
    effects div
    requires ht_keys.count >= 65536 && ht_ids.count >= 65536 && queue.count >= 25000 && wd_dist.count >= 25000 && wd_link.count >= 200000 && count_buf.count >= 1
} {
    WalkingDistance.init_tables(&ht_keys, &ht_ids, &queue, &wd_dist, &wd_link, &count_buf)
}

/// WASM export: optimal 4×4 IDA* + Walking Distance + Linear Conflict solver.
pub fun solve_4x4_wd(
    _ board: u64,
    max_nodes: u64,
    _ ht_keys: Span<u64>,
    _ ht_ids: Span<u16>,
    _ wd_dist: Span<u8>,
    _ wd_link: Span<u16>,
    path_out: inout Span<u8>,
    stats: inout Span<u64>,
) -> u32
spec {
    effects div
    requires ht_keys.count >= 65536 && ht_ids.count >= 65536 && wd_dist.count >= 25000 && wd_link.count >= 200000 && path_out.count >= 128 && stats.count >= 2
} {
    WalkingDistance.solve_4x4_wd(
        board,
        max_nodes: max_nodes,
        ht_keys,
        ht_ids,
        wd_dist,
        wd_link,
        &path_out,
        &stats,
    )
}

/// WASM export: fast uniform O(1)-parity 4×4 board generator.
pub fun generate_4x4_fast(seed: u64, out: inout Span<u64>) -> u64
spec { effects div } {
    WalkingDistance.generate_4x4_fast(seed: seed, &out)
}

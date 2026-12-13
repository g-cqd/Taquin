draft mod aemi.benchmarks.taquin_wd

native "al" fun SplitMix64__step(_ state: u64) -> u64
native "al" fun SplitMix64__mix(_ state: u64) -> u64
native "al" fun Taquin__Width4__get_tile(_ board: u64, at pos: usize) -> u8
native "al" fun Taquin__Width4__swap_cells(_ board: u64, _ a: usize, _ b: usize) -> u64
native "al" fun Taquin__Width4__slide_blank(_ board: u64, blank: usize, next: usize) -> u64
native "al" fun Taquin__Width4__find_blank(_ board: u64) -> usize
native "al" fun Taquin__Width4__step_blank(_ blank: usize, dir: u8) -> usize

/// 60-bit register-packed IDA*+WD search state (wd_r:16 | wd_c:16 | blank:4 | md_x:7 | md_y:7 | g:7 | last_dir:3).
struct WdState {
    fun pack(blank: usize, wd_r: u16, wd_c: u16, md_x: u32, md_y: u32, g: u32, last_dir: u8 = 4) -> u64 {
        let lo: u64 = (wd_r as u64) | ((wd_c as u64) << 16) | ((blank as u64) << 32)
        let hi: u64 = ((md_x as u64) << 36) | ((md_y as u64) << 43) | ((g as u64) << 50) | ((last_dir as u64) << 57)
        lo | hi
    }
    fun wd_r(_ s: u64) -> u16 { (s & 0xFFFF) as u16 }
    fun wd_c(_ s: u64) -> u16 { ((s >> 16) & 0xFFFF) as u16 }
    fun blank(_ s: u64) -> usize { ((s >> 32) & 15) as usize }
    fun md_x(_ s: u64) -> u32 { ((s >> 36) & 127) as u32 }
    fun md_y(_ s: u64) -> u32 { ((s >> 43) & 127) as u32 }
    fun g(_ s: u64) -> u32 { ((s >> 50) & 127) as u32 }
    fun last_dir(_ s: u64) -> u8 { ((s >> 57) & 7) as u8 }
}

/// Stateful Lemire (2019) unbiased multiply-high sampler for fast 4×4 generation.
struct WdRng {
    var state: u64

    fun next_bounded(mut self, _ limit: u64) -> usize
    spec { effects div } {
        var m: u64 = 0
        for true {
            self.state = SplitMix64__step(self.state)
            let r: u64 = SplitMix64__mix(self.state) & 0xFFFFFFFF
            m = r *% limit
            let lo: u64 = m & 0xFFFFFFFF
            if lo >= limit || lo >= ((0x100000000 -% limit) % limit) { break }
        }
        (m >> 32) as usize
    }
}

/// Lemire (2019, DOI:10.1145/3230636) + Johnson-Story (1879, DOI:10.2307/2369492) O(1) parity
/// bijection generator + Takahashi (1999) 24,964-state Walking Distance fused with axis-decomposed
/// Linear Conflict (Hansson-Mayer-Yung 1992, DOI:10.1016/0020-0255(92)90070-O):
///   h(s) = max(WD_rows(s), MD_y(s) + LC_rows(s)) + max(WD_cols(s), MD_x(s) + LC_cols(s)).
pub struct WalkingDistance {
    pub fun goal_state() -> u64 { 0x3000040000400004 }
    fun abs_diff(_ a: u32, _ b: u32) -> u32 { a >= b ? (a - b) : (b - a) }
    fun hash_slot(_ key: u64) -> usize { (SplitMix64__mix(key) & 65535) as usize }

    fun intern_state(_ key: u64, dist: u8, mut ht_keys: Span<u64>, mut ht_ids: Span<u16>, mut queue: Span<u64>, mut wd_dist: Span<u8>, mut count_buf: Span<u64>) -> u16
    spec { effects div } {
        var slot: usize = WalkingDistance.hash_slot(key)
        for true {
            let existing: u64 = ht_keys[slot]
            if existing == key { return ht_ids[slot] }
            if existing == 0 {
                let id: usize = count_buf[0] as usize
                ht_keys[slot] = key
                ht_ids[slot] = id as u16
                queue[id] = key
                wd_dist[id] = dist
                count_buf[0] = (id + 1) as u64
                return id as u16
            }
            slot = (slot + 1) & 65535
        }
        0
    }

    fun blank_row_of(_ state: u64) -> usize {
        for r in 0..4 {
            let rb: u64 = (state >> ((r as u64) * 16)) & 0xFFFF
            let s: u64 = (rb & 15) + ((rb >> 4) & 15) + ((rb >> 8) & 15) + ((rb >> 12) & 15)
            if s == 3 { return r }
        }
        3
    }

    fun expand_wd_state(cur_id: usize, mut ht_keys: Span<u64>, mut ht_ids: Span<u16>, mut queue: Span<u64>, mut wd_dist: Span<u8>, mut wd_link: Span<u16>, mut count_buf: Span<u64>)
    spec { effects div } {
        let state: u64 = queue[cur_id]
        let next_dist: u8 = wd_dist[cur_id] +% 1
        let br: usize = WalkingDistance.blank_row_of(state)
        let base: usize = cur_id * 8
        for k in 0..8 { wd_link[base + k] = 65535 }
        if br > 0 {
            let src_r: usize = br - 1
            for g in 0..4 {
                let src_sh: u64 = ((src_r * 4 + g) as u64) * 4
                if ((state >> src_sh) & 15) > 0 {
                    let dst_sh: u64 = ((br * 4 + g) as u64) * 4
                    let nxt: u64 = (state -% (1 << src_sh)) +% (1 << dst_sh)
                    wd_link[base + g] = WalkingDistance.intern_state(nxt, dist: next_dist, mut ht_keys, mut ht_ids, mut queue, mut wd_dist, mut count_buf)
                }
            }
        }
        if br < 3 {
            let src_r: usize = br + 1
            for g in 0..4 {
                let src_sh: u64 = ((src_r * 4 + g) as u64) * 4
                if ((state >> src_sh) & 15) > 0 {
                    let dst_sh: u64 = ((br * 4 + g) as u64) * 4
                    let nxt: u64 = (state -% (1 << src_sh)) +% (1 << dst_sh)
                    wd_link[base + 4 + g] = WalkingDistance.intern_state(nxt, dist: next_dist, mut ht_keys, mut ht_ids, mut queue, mut wd_dist, mut count_buf)
                }
            }
        }
    }

    pub fun init_tables(mut ht_keys: Span<u64>, mut ht_ids: Span<u16>, mut queue: Span<u64>, mut wd_dist: Span<u8>, mut wd_link: Span<u16>, mut count_buf: Span<u64>) -> u32
    spec { effects div } {
        for i in 0..65536 { ht_keys[i] = 0 }
        count_buf[0] = 0
        let _ = WalkingDistance.intern_state(WalkingDistance.goal_state(), dist: 0, mut ht_keys, mut ht_ids, mut queue, mut wd_dist, mut count_buf)
        var head: usize = 0
        for head < (count_buf[0] as usize) {
            WalkingDistance.expand_wd_state(cur_id: head, mut ht_keys, mut ht_ids, mut queue, mut wd_dist, mut wd_link, mut count_buf)
            head += 1
        }
        count_buf[0] as u32
    }

    fun lookup_id(_ key: u64, _ ht_keys: Span<u64>, _ ht_ids: Span<u16>) -> u16
    spec { effects div } {
        var slot: usize = WalkingDistance.hash_slot(key)
        for true {
            let k: u64 = ht_keys[slot]
            if k == key { return ht_ids[slot] }
            if k == 0 { return 0 }
            slot = (slot + 1) & 65535
        }
        0
    }

    fun row_histogram(_ board: u64) -> u64 {
        var hist: u64 = 0
        for pos in 0..16 {
            let t: u8 = Taquin__Width4__get_tile(board, at: pos)
            if t != 0 { hist = hist +% (1 << ((((pos >> 2) * 4 + (((t as usize) - 1) >> 2)) as u64) * 4)) }
        }
        hist
    }

    fun col_histogram(_ board: u64) -> u64 {
        var hist: u64 = 0
        for pos in 0..16 {
            let t: u8 = Taquin__Width4__get_tile(board, at: pos)
            if t != 0 { hist = hist +% (1 << ((((pos & 3) * 4 + (((t as usize) - 1) & 3)) as u64) * 4)) }
        }
        hist
    }

    fun md_x_total(_ board: u64) -> u32 {
        var s: u32 = 0
        for pos in 0..16 {
            let t: u8 = Taquin__Width4__get_tile(board, at: pos)
            if t != 0 { s = s +% WalkingDistance.abs_diff((pos & 3) as u32, ((t as u32) - 1) & 3) }
        }
        s
    }

    fun md_y_total(_ board: u64) -> u32 {
        var s: u32 = 0
        for pos in 0..16 {
            let t: u8 = Taquin__Width4__get_tile(board, at: pos)
            if t != 0 { s = s +% WalkingDistance.abs_diff((pos >> 2) as u32, ((t as u32) - 1) >> 2) }
        }
        s
    }

    fun lc_rows(_ board: u64) -> u32 {
        var c: u32 = 0
        for r in 0..4 {
            let row_base: usize = r * 4
            var max_g: u32 = 0
            for col in 0..4 {
                let t: u8 = Taquin__Width4__get_tile(board, at: row_base + col)
                if t != 0 && (((t as usize) - 1) >> 2) == r {
                    let g: u32 = (((t as u32) - 1) & 3) + 1
                    if g > max_g { max_g = g } else { c = c +% 2 }
                }
            }
        }
        c
    }

    fun lc_cols(_ board: u64) -> u32 {
        var c: u32 = 0
        for col in 0..4 {
            var max_g: u32 = 0
            for r in 0..4 {
                let t: u8 = Taquin__Width4__get_tile(board, at: r * 4 + col)
                if t != 0 && (((t as usize) - 1) & 3) == col {
                    let g: u32 = (((t as u32) - 1) >> 2) + 1
                    if g > max_g { max_g = g } else { c = c +% 2 }
                }
            }
        }
        c
    }

    fun next_wd_r(wd_r: u16, dir: u8, tile: u8, _ wd_link: Span<u16>) -> u16 {
        if dir < 2 { return wd_r }
        let gr: usize = ((tile as usize) - 1) >> 2
        wd_link[(wd_r as usize) * 8 + (dir == 2 ? gr : (4 + gr))]
    }

    fun next_wd_c(wd_c: u16, dir: u8, tile: u8, _ wd_link: Span<u16>) -> u16 {
        if dir >= 2 { return wd_c }
        let gc: usize = ((tile as usize) - 1) & 3
        wd_link[(wd_c as usize) * 8 + (dir == 0 ? gc : (4 + gc))]
    }

    fun fused_h(_ board: u64, wdr: u32, wdc: u32, md_x: u32, md_y: u32, g: u32, bound: u32 = 255) -> u32 {
        let base_wd: u32 = wdr +% wdc
        if (g +% base_wd) > bound { return base_wd }
        let v_lc: u32 = md_y +% WalkingDistance.lc_rows(board)
        let h_lc: u32 = md_x +% WalkingDistance.lc_cols(board)
        (wdr > v_lc ? wdr : v_lc) +% (wdc > h_lc ? wdc : h_lc)
    }

    fun next_md_x(md_x: u32, tile: u8, from: usize, to: usize, dir: u8) -> u32 {
        if dir >= 2 { return md_x }
        let gx: u32 = ((tile as u32) - 1) & 3
        (md_x -% WalkingDistance.abs_diff((from & 3) as u32, gx)) +% WalkingDistance.abs_diff((to & 3) as u32, gx)
    }

    fun next_md_y(md_y: u32, tile: u8, from: usize, to: usize, dir: u8) -> u32 {
        if dir < 2 { return md_y }
        let gy: u32 = ((tile as u32) - 1) >> 2
        (md_y -% WalkingDistance.abs_diff((from >> 2) as u32, gy)) +% WalkingDistance.abs_diff((to >> 2) as u32, gy)
    }

    fun ida_wd_dfs(_ board: u64, state: u64, bound: u32, max_nodes: u64, _ wd_dist: Span<u8>, _ wd_link: Span<u16>, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        stats[0] = stats[0] +% 1
        if stats[0] > max_nodes { return 0x7FFFFFFE }
        let wd_r: u16 = WdState.wd_r(state)
        let wd_c: u16 = WdState.wd_c(state)
        let blank: usize = WdState.blank(state)
        let md_x: u32 = WdState.md_x(state)
        let md_y: u32 = WdState.md_y(state)
        let g: u32 = WdState.g(state)
        let last_dir: u8 = WdState.last_dir(state)
        let h: u32 = WalkingDistance.fused_h(board, wdr: wd_dist[wd_r as usize] as u32, wdc: wd_dist[wd_c as usize] as u32, md_x: md_x, md_y: md_y, g: g, bound: bound)
        let f: u32 = g +% h
        if f > bound { return f }
        if (md_x +% md_y) == 0 {
            stats[1] = g as u64
            return 0
        }
        var min_over: u32 = 0x7FFFFFFF
        for d in 0..4 {
            let dir: u8 = d as u8
            if last_dir < 4 && dir == (last_dir ^ 1) { continue }
            let nxt: usize = Taquin__Width4__step_blank(blank, dir: dir)
            if nxt >= 16 { continue }
            let tile: u8 = Taquin__Width4__get_tile(board, at: nxt)
            let nb: u64 = Taquin__Width4__slide_blank(board, blank: blank, next: nxt)
            let next_state: u64 = WdState.pack(
                blank: nxt,
                wd_r: WalkingDistance.next_wd_r(wd_r: wd_r, dir: dir, tile: tile, wd_link),
                wd_c: WalkingDistance.next_wd_c(wd_c: wd_c, dir: dir, tile: tile, wd_link),
                md_x: WalkingDistance.next_md_x(md_x: md_x, tile: tile, from: nxt, to: blank, dir: dir),
                md_y: WalkingDistance.next_md_y(md_y: md_y, tile: tile, from: nxt, to: blank, dir: dir),
                g: g +% 1,
                last_dir: dir,
            )
            let t: u32 = WalkingDistance.ida_wd_dfs(nb, state: next_state, bound: bound, max_nodes: max_nodes, wd_dist, wd_link, mut path_out, mut stats)
            if t == 0 {
                path_out[g as usize] = dir
                return 0
            }
            if t == 0x7FFFFFFE { return 0x7FFFFFFE }
            if t < min_over { min_over = t }
        }
        min_over
    }

    pub fun solve_4x4_wd(_ board: u64, max_nodes: u64, _ ht_keys: Span<u64>, _ ht_ids: Span<u16>, _ wd_dist: Span<u8>, _ wd_link: Span<u16>, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
    spec { effects div } {
        let md_x: u32 = WalkingDistance.md_x_total(board)
        let md_y: u32 = WalkingDistance.md_y_total(board)
        if (md_x +% md_y) == 0 {
            stats[1] = 0
            return 0
        }
        let wd_r: u16 = WalkingDistance.lookup_id(WalkingDistance.row_histogram(board), ht_keys, ht_ids)
        let wd_c: u16 = WalkingDistance.lookup_id(WalkingDistance.col_histogram(board), ht_keys, ht_ids)
        let root_state: u64 = WdState.pack(blank: Taquin__Width4__find_blank(board), wd_r: wd_r, wd_c: wd_c, md_x: md_x, md_y: md_y, g: 0)
        var bound: u32 = WalkingDistance.fused_h(board, wdr: wd_dist[wd_r as usize] as u32, wdc: wd_dist[wd_c as usize] as u32, md_x: md_x, md_y: md_y, g: 0)
        for true {
            let t: u32 = WalkingDistance.ida_wd_dfs(board, state: root_state, bound: bound, max_nodes: max_nodes, wd_dist, wd_link, mut path_out, mut stats)
            if t == 0 { return stats[1] as u32 }
            if t >= 0x7FFFFFFE { return t }
            bound = t
        }
        0x7FFFFFFF
    }

    pub fun generate_4x4_fast(seed: u64, mut out: Span<u64>) -> u64
    spec { effects div } {
        var rng = WdRng(state: seed)
        var checksum: u64 = 0
        for idx in 0..out.count {
            var b: u64 = 0x0FEDCBA987654321
            var parity: u32 = 0
            var blank: usize = 15
            var rem: usize = 15
            for rem > 0 {
                let j: usize = rng.next_bounded((rem + 1) as u64)
                if j != rem {
                    b = Taquin__Width4__swap_cells(b, rem, j)
                    parity ^= 1
                    if blank == rem { blank = j } else if blank == j { blank = rem }
                }
                rem -= 1
            }
            let bdist: usize = (3 - (blank >> 2)) + (3 - (blank & 3))
            if (parity ^ ((bdist & 1) as u32)) != 0 {
                let a: usize = blank == 0 ? 1 : 0
                let c: usize = (a + 1) == blank ? (a + 2) : (a + 1)
                b = Taquin__Width4__swap_cells(b, a, c)
            }
            out[idx] = b
            checksum ^= b
        }
        checksum
    }
}

pub fun wd_init(mut ht_keys: Span<u64>, mut ht_ids: Span<u16>, mut queue: Span<u64>, mut wd_dist: Span<u8>, mut wd_link: Span<u16>, mut count_buf: Span<u64>) -> u32
spec { effects div } { WalkingDistance.init_tables(mut ht_keys, mut ht_ids, mut queue, mut wd_dist, mut wd_link, mut count_buf) }

pub fun solve_4x4_wd(_ board: u64, max_nodes: u64, _ ht_keys: Span<u64>, _ ht_ids: Span<u16>, _ wd_dist: Span<u8>, _ wd_link: Span<u16>, mut path_out: Span<u8>, mut stats: Span<u64>) -> u32
spec { effects div } { WalkingDistance.solve_4x4_wd(board, max_nodes: max_nodes, ht_keys, ht_ids, wd_dist, wd_link, mut path_out, mut stats) }

pub fun generate_4x4_fast(seed: u64, mut out: Span<u64>) -> u64
spec { effects div } { WalkingDistance.generate_4x4_fast(seed: seed, mut out) }

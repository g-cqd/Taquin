// WebAssembly backend compiled directly from `al`
// (taquin_board.al + taquin_solver.al + taquin_any.al + taquin_constructive.al + taquin_wd.al).
// Memory layout (--stack-first --initial-memory=1572864, 24 pages = 1.5 MiB):
//   [0 .. 65536)         : 64 KiB WASM call stack
//   [65536 .. 69632)     : path_out (4096 bytes)
//   [69632 .. 69648)     : stats (2 x u64: expanded nodes, depth)
//   [69664 .. 69672)     : out_board (1 x u64)
//   [70000 .. 70128)     : any_board (128 bytes)
//   [70256 .. 70768)     : constructive scratch (512 bytes)
//   [71024 .. 71152)     : sub_path (128 bytes)
//   [71296 .. 71312)     : sub_stats (2 x u64)
//   [163840 .. 1460016)  : 24,964-state Walking Distance BFS tables (built in ~1.6 ms on boot)
(function (global) {
	const PATH_OFFSET = 65536;
	const PATH_LEN = 4096;
	const STATS_OFFSET = 69632;
	const OUT_OFFSET = 69664;
	const ANY_OFFSET = 70000;
	const SCRATCH_OFFSET = 70256;
	const SUB_PATH_OFFSET = 71024;
	const SUB_STATS_OFFSET = 71296;
	const HT_KEYS_OFFSET = 163840;
	const HT_IDS_OFFSET = 688128;
	const QUEUE_OFFSET = 819200;
	const WD_DIST_OFFSET = 1024000;
	const WD_LINK_OFFSET = 1056768;
	const WD_CNT_OFFSET = 1460000;
	const DESC_BASE = 72000;
	const WD_MAX_NODES = 6000000n;
	const DIRS = ["R", "L", "D", "U"];

	let exportsObj = null;
	let wdReady = false;
	let readyPromise = null;

	function spanDesc(slot, ptr, len) {
		const off = DESC_BASE + slot * 16;
		const dv = new DataView(exportsObj.memory.buffer);
		dv.setUint32(off, ptr, true);
		dv.setUint32(off + 4, 0, true);
		dv.setBigUint64(off + 8, BigInt(len), true);
		return off;
	}

	function randomSeed64() {
		if (global.crypto && typeof global.crypto.getRandomValues === "function") {
			const buf = new Uint32Array(2);
			global.crypto.getRandomValues(buf);
			return (BigInt(buf[0]) << 32n) | BigInt(buf[1]);
		}
		const hi = BigInt(Math.floor(Math.random() * 0x100000000));
		const lo = BigInt(Math.floor(Math.random() * 0x100000000));
		return (hi << 32n) | lo;
	}

	function pack(sequence) {
		let board = 0n;
		for (let i = 0; i < sequence.length; i++) {
			board |= BigInt(sequence[i] & 0xf) << BigInt(i * 4);
		}
		return board;
	}

	function unpack(board, width) {
		const len = width * width;
		const seq = new Array(len);
		for (let i = 0; i < len; i++) {
			seq[i] = Number((board >> BigInt(i * 4)) & 0xfn);
		}
		return seq;
	}

	function initWalkingDistance() {
		if (!exportsObj || typeof exportsObj.wd_init !== "function") {
			wdReady = false;
			return;
		}
		const states = exportsObj.wd_init(
			spanDesc(0, HT_KEYS_OFFSET, 65536),
			spanDesc(1, HT_IDS_OFFSET, 65536),
			spanDesc(2, QUEUE_OFFSET, 25000),
			spanDesc(3, WD_DIST_OFFSET, 25000),
			spanDesc(4, WD_LINK_OFFSET, 200000),
			spanDesc(5, WD_CNT_OFFSET, 2)
		);
		wdReady = states === 24964;
	}

	function load(wasmUrl = "taquin.wasm") {
		if (readyPromise) {
			return readyPromise;
		}
		if (typeof WebAssembly !== "object" || typeof fetch !== "function") {
			readyPromise = Promise.resolve(false);
			return readyPromise;
		}
		readyPromise = (async () => {
			try {
				const resp = await fetch(wasmUrl);
				if (!resp.ok) {
					return false;
				}
				const bytes = await resp.arrayBuffer();
				const { instance } = await WebAssembly.instantiate(bytes, {});
				exportsObj = instance.exports;
				initWalkingDistance();
				return true;
			} catch (_err) {
				exportsObj = null;
				wdReady = false;
				return false;
			}
		})();
		return readyPromise;
	}

	function initFromBytes(bytes) {
		return WebAssembly.instantiate(bytes, {}).then(({ instance }) => {
			exportsObj = instance.exports;
			initWalkingDistance();
			return true;
		});
	}

	function isReady(width) {
		if (!exportsObj) {
			return false;
		}
		if (width === undefined) {
			return true;
		}
		return width >= 3 && width <= 10;
	}

	function generate(width, seed = undefined) {
		if (!isReady(width)) {
			return null;
		}
		const s = seed !== undefined ? BigInt(seed) : randomSeed64();
		if (width === 3) {
			const outU64 = new BigUint64Array(exportsObj.memory.buffer, OUT_OFFSET, 1);
			exportsObj.generate_3x3(s, spanDesc(6, OUT_OFFSET, 1));
			return unpack(outU64[0], 3);
		}
		if (width === 4 && typeof exportsObj.generate_4x4_fast === "function") {
			const outU64 = new BigUint64Array(exportsObj.memory.buffer, OUT_OFFSET, 1);
			exportsObj.generate_4x4_fast(s, spanDesc(6, OUT_OFFSET, 1));
			return unpack(outU64[0], 4);
		}
		const len = width * width;
		exportsObj.any_generate(BigInt(width), s, spanDesc(6, ANY_OFFSET, len));
		return Array.from(new Uint8Array(exportsObj.memory.buffer, ANY_OFFSET, len));
	}

	function solve(sequence, width) {
		if (!isReady(width)) {
			return null;
		}
		const statsU64 = new BigUint64Array(exportsObj.memory.buffer, STATS_OFFSET, 2);
		statsU64[0] = 0n;
		statsU64[1] = 0n;
		let moveCount = 0;

		if (width === 3) {
			const board = pack(sequence);
			moveCount = exportsObj.solve_3x3(board, spanDesc(7, PATH_OFFSET, 128), spanDesc(8, STATS_OFFSET, 2));
			if (moveCount >= 0x7ffffffe || moveCount > 128) {
				return null;
			}
			if (!exportsObj.taquin3_verify(board, PATH_OFFSET, 128n, BigInt(moveCount))) {
				return null;
			}
		} else if (width === 4 && wdReady) {
			const board = pack(sequence);
			moveCount = exportsObj.solve_4x4_wd(
				board, WD_MAX_NODES,
				HT_KEYS_OFFSET, 65536n,
				HT_IDS_OFFSET, 65536n,
				WD_DIST_OFFSET, 25000n,
				WD_LINK_OFFSET, 200000n,
				spanDesc(7, PATH_OFFSET, 128),
				spanDesc(8, STATS_OFFSET, 2)
			);
			if (moveCount < 0x7ffffffe && moveCount <= 128) {
				if (!exportsObj.taquin4_verify(board, PATH_OFFSET, 128n, BigInt(moveCount))) {
					return null;
				}
			} else {
				const mem = new Uint8Array(exportsObj.memory.buffer, ANY_OFFSET, sequence.length);
				for (let i = 0; i < sequence.length; i++) mem[i] = sequence[i];
				moveCount = exportsObj.any_solve_constructive(
					spanDesc(9, ANY_OFFSET, sequence.length), 4n,
					spanDesc(10, SCRATCH_OFFSET, 512),
					spanDesc(11, SUB_PATH_OFFSET, 128),
					spanDesc(12, SUB_STATS_OFFSET, 2),
					spanDesc(7, PATH_OFFSET, PATH_LEN),
					spanDesc(8, STATS_OFFSET, 2)
				);
			}
		} else {
			const mem = new Uint8Array(exportsObj.memory.buffer, ANY_OFFSET, sequence.length);
			for (let i = 0; i < sequence.length; i++) mem[i] = sequence[i];
			moveCount = exportsObj.any_solve_constructive(
				spanDesc(9, ANY_OFFSET, sequence.length), BigInt(width),
				spanDesc(10, SCRATCH_OFFSET, 512),
				spanDesc(11, SUB_PATH_OFFSET, 128),
				spanDesc(12, SUB_STATS_OFFSET, 2),
				spanDesc(7, PATH_OFFSET, PATH_LEN),
				spanDesc(8, STATS_OFFSET, 2)
			);
		}

		if (moveCount >= 0x7ffffffe || moveCount > PATH_LEN) {
			return null;
		}
		const pathU8 = new Uint8Array(exportsObj.memory.buffer, PATH_OFFSET, moveCount);
		const moves = new Array(moveCount);
		for (let i = 0; i < moveCount; i++) {
			moves[i] = DIRS[pathU8[i]];
		}
		return {
			moves,
			nodes: Number(statsU64[0]),
			depth: moveCount
		};
	}

	global.TaquinWasm = {
		load,
		initFromBytes,
		isReady,
		pack,
		unpack,
		generate,
		solve
	};
})(typeof window !== "undefined" ? window : globalThis);

// WebAssembly backend compiled directly from `al` (wasm/taquin_board.al + wasm/taquin_solver.al).
// Memory layout (--stack-first --initial-memory=131072):
//   [0 .. 65536)      : 64 KiB WASM call stack
//   [65536 .. 65664)  : path_out (128 bytes)
//   [65664 .. 65680)  : stats (2 x u64: expanded nodes, solution depth)
//   [65680 .. 65688)  : out_board (1 x u64)
(function (global) {
	const PATH_OFFSET = 65536;
	const PATH_LEN = 128;
	const STATS_OFFSET = 65664;
	const OUT_OFFSET = 65680;
	const DIRS = ["R", "L", "D", "U"];

	let exportsObj = null;
	let readyPromise = null;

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
				return true;
			} catch (_err) {
				exportsObj = null;
				return false;
			}
		})();
		return readyPromise;
	}

	function initFromBytes(bytes) {
		return WebAssembly.instantiate(bytes, {}).then(({ instance }) => {
			exportsObj = instance.exports;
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
		return width === 3 || width === 4;
	}

	function generate(width, seed = undefined) {
		if (!isReady(width)) {
			return null;
		}
		const s = seed !== undefined ? BigInt(seed) : randomSeed64();
		const outU64 = new BigUint64Array(exportsObj.memory.buffer, OUT_OFFSET, 1);
		if (width === 3) {
			exportsObj.generate_3x3(s, OUT_OFFSET, 1n);
		} else {
			exportsObj.generate_4x4(s, OUT_OFFSET, 1n);
		}
		return unpack(outU64[0], width);
	}

	function solve(sequence, width) {
		if (!isReady(width)) {
			return null;
		}
		const board = pack(sequence);
		const statsU64 = new BigUint64Array(exportsObj.memory.buffer, STATS_OFFSET, 2);
		statsU64[0] = 0n;
		statsU64[1] = 0n;

		const moveCount =
			width === 3
				? exportsObj.solve_3x3(board, PATH_OFFSET, BigInt(PATH_LEN), STATS_OFFSET, 2n)
				: exportsObj.solve_4x4(board, PATH_OFFSET, BigInt(PATH_LEN), STATS_OFFSET, 2n);

		if (moveCount >= 0x7fffffff || moveCount > PATH_LEN) {
			return null;
		}
		const verified =
			width === 3
				? exportsObj.taquin3_verify(board, PATH_OFFSET, BigInt(PATH_LEN), BigInt(moveCount))
				: exportsObj.taquin4_verify(board, PATH_OFFSET, BigInt(PATH_LEN), BigInt(moveCount));
		if (!verified) {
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

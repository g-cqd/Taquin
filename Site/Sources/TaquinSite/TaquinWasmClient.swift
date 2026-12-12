/// Pure-WASM `al` controller appended to the `AmpersandCompiler`-generated ES module.
///
/// Supports arbitrary grid sizes `3×3` through `10×10` 100% inside `../taquin.wasm`:
/// - `3×3` & `4×4`: bit-packed 64-bit `Taquin<Width3>` / `Taquin<Width4>` (FormalSAT-proven,
///   optimal Manhattan + Linear Conflict IDA*).
/// - `5×5` .. `10×10`: `TaquinAny` (`Span<u8>` up to 100 cells: `any_scramble`, `any_manhattan`,
///   `any_disorder`, `any_inversions`, `any_solve` IDA*).
enum TaquinWasmClient {
    static let controllerJS = #"""
// Memory layout (--stack-first --initial-memory=1572864, 24 pages = 1.5 MiB):
//   [0 .. 65536)         : 64 KiB WASM call stack
//   [65536 .. 69632)     : path_out (4096 bytes — fits 10x10 solutions cleanly)
//   [69632 .. 69648)     : stats (2 x u64: expanded nodes, depth)
//   [69664 .. 69672)     : out_board (1 x u64 for 3x3 & 4x4)
//   [70000 .. 70128)     : any_board (128 bytes for 4x4 .. 10x10)
//   [70256 .. 70768)     : scratch (512 bytes for constructive BFS)
//   [71024 .. 71152)     : sub_path (128 bytes for final optimal 3x3)
//   [71296 .. 71312)     : sub_stats (2 x u64)
//   [163840 .. 1460016)  : Takahashi 24,964-state Walking Distance tables (built in ~1.6 ms on boot)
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
const WD_MAX_NODES = 6000000n;
const MIN_WIDTH = 3;
const MAX_WIDTH = 10;
const DIRS = ["R", "L", "D", "U"];
const DIR_LABELS = { R: "→ Right", L: "← Left", D: "↓ Down", U: "↑ Up" };

const rt = boot();

const boardEl = document.getElementById("tq-board");
const tableBodyEl = document.getElementById("tq-table-body");
const btnNew = document.getElementById("tq-btn-new");
const btnSolve = document.getElementById("tq-btn-solve");
const btnStep = document.getElementById("tq-btn-step");
const btnPlay = document.getElementById("tq-btn-play");
const btnReset = document.getElementById("tq-btn-reset");
const btnSizeDec = document.getElementById("tq-size-dec");
const btnSizeInc = document.getElementById("tq-size-inc");
const toggleHints = document.getElementById("tq-toggle-hints");
const tabSolution = document.getElementById("tq-tab-solution");
const tabHistory = document.getElementById("tq-tab-history");

let wasm = null;
let wdReady = false;
let width = 3;
let initialTiles = [];
let tiles = [];
let movesCount = 0;
let historySteps = [];   // [{ label, tiles, md, dis, inv }]
let solutionMoves = [];  // ["R", "D", ...]
let solutionSteps = [];  // [{ label, tiles, md, dis, inv }]
let solutionIdx = 0;
let activeTab = "solution"; // "solution" | "history"
let playTimer = null;

function randomSeed64() {
  const buf = new Uint32Array(2);
  crypto.getRandomValues(buf);
  return (BigInt(buf[0]) << 32n) | BigInt(buf[1]);
}

function pack64(arr) {
  let b = 0n;
  for (let i = 0; i < arr.length; i++) b |= BigInt(arr[i] & 0xf) << BigInt(i * 4);
  return b;
}

function unpack64(b, w) {
  const n = w * w;
  const out = new Array(n);
  for (let i = 0; i < n; i++) out[i] = Number((b >> BigInt(i * 4)) & 0xfn);
  return out;
}

function writeAny(arr) {
  const mem = new Uint8Array(wasm.memory.buffer, ANY_OFFSET, arr.length);
  for (let i = 0; i < arr.length; i++) mem[i] = arr[i];
}

function readAny(len) {
  return Array.from(new Uint8Array(wasm.memory.buffer, ANY_OFFSET, len));
}

function findBlank(arr) {
  return arr.indexOf(0);
}

function stepBlank(blank, dir, w) {
  const x = blank % w;
  const y = Math.floor(blank / w);
  if (dir === "R") return x > 0 ? blank - 1 : -1;
  if (dir === "L") return x + 1 < w ? blank + 1 : -1;
  if (dir === "D") return y > 0 ? blank - w : -1;
  if (dir === "U") return y + 1 < w ? blank + w : -1;
  return -1;
}

function slideTiles(arr, blank, next) {
  const copy = arr.slice();
  copy[blank] = copy[next];
  copy[next] = 0;
  return copy;
}

function measureBoard(arr, w) {
  if (w === 3 || w === 4) {
    const b = pack64(arr);
    const md = w === 3 ? wasm.Taquin__Width3__manhattan(b) : wasm.Taquin__Width4__manhattan(b);
    const inv = w === 3 ? wasm.Taquin__Width3__inversions(b) : wasm.Taquin__Width4__inversions(b);
    let dis = 0;
    for (let i = 0; i < arr.length; i++) if (arr[i] !== 0 && arr[i] !== i + 1) dis++;
    return { md, dis, inv };
  }
  writeAny(arr);
  const len = BigInt(arr.length);
  const wb = BigInt(w);
  return {
    md: wasm.any_manhattan(ANY_OFFSET, len, wb),
    dis: wasm.any_disorder(ANY_OFFSET, len, wb),
    inv: wasm.any_inversions(ANY_OFFSET, len, wb)
  };
}

function stopPlayback() {
  if (playTimer !== null) {
    clearInterval(playTimer);
    playTimer = null;
    btnPlay.textContent = "Play";
  }
}

function setActiveTab(tab) {
  activeTab = tab;
  tabSolution.classList.toggle("tq-tab-active", tab === "solution");
  tabHistory.classList.toggle("tq-tab-active", tab === "history");
  renderStepTable();
}

function updateMetrics() {
  if (!wasm) return;
  const { md, dis, inv } = measureBoard(tiles, width);
  const won = dis === 0;
  rt.set("moves", movesCount);
  rt.set("manhattan", md);
  rt.set("disorder", dis);
  rt.set("inversions", inv);
  rt.set("gridLabel", `${width}×${width}`);
  rt.set("historyCount", String(Math.max(0, historySteps.length - 1)));
  rt.set("solutionCount", solutionMoves.length > 0 ? `${solutionIdx}/${solutionMoves.length}` : "—");
  rt.set("statusText", won ? `Solved in ${movesCount} moves` : `${width}×${width} · Solvable`);
  btnSizeDec.disabled = width <= MIN_WIDTH;
  btnSizeInc.disabled = width >= MAX_WIDTH;
  btnStep.disabled = solutionMoves.length === 0 || solutionIdx >= solutionMoves.length || won;
  btnPlay.disabled = solutionMoves.length === 0 || solutionIdx >= solutionMoves.length || won;
  btnReset.disabled = movesCount === 0;
}

function renderBoard() {
  boardEl.style.setProperty("--tq-cols", String(width));
  boardEl.classList.toggle("tq-board-compact", width === 4 || width === 5);
  boardEl.classList.toggle("tq-board-dense", width === 6 || width === 7);
  boardEl.classList.toggle("tq-board-micro", width >= 8);

  const blank = findBlank(tiles);
  const bx = blank % width;
  const by = Math.floor(blank / width);
  const frag = document.createDocumentFragment();
  for (let i = 0; i < tiles.length; i++) {
    const val = tiles[i];
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "tq-tile";
    if (val === 0) {
      btn.classList.add("tq-tile-empty");
      btn.disabled = true;
      btn.setAttribute("aria-label", "Empty slot");
    } else {
      btn.textContent = String(val);
      if (val === i + 1) btn.classList.add("tq-tile-home");
      const x = i % width;
      const y = Math.floor(i / width);
      if (Math.abs(x - bx) + Math.abs(y - by) === 1) {
        btn.classList.add("tq-tile-movable");
        btn.dataset.idx = String(i);
      } else {
        btn.disabled = true;
      }
    }
    frag.appendChild(btn);
  }
  boardEl.replaceChildren(frag);
}

function makeNumCell(value) {
  const el = document.createElement("span");
  el.className = "tq-col-num";
  if (value === 0) el.classList.add("tq-num-zero");
  el.textContent = String(value);
  return el;
}

function renderStepTable() {
  const steps = activeTab === "solution" ? solutionSteps : historySteps;
  const activeIdx = activeTab === "solution" ? solutionIdx : historySteps.length - 1;
  if (steps.length === 0) {
    const note = document.createElement("span");
    note.className = "tq-empty-note";
    note.textContent =
      activeTab === "solution"
        ? "Click Solve (IDA*) to compute every optimal step, or switch to Your Moves."
        : "No moves recorded yet. Use arrow keys, swipe, or click any adjacent tile.";
    tableBodyEl.replaceChildren(note);
    return;
  }

  const frag = document.createDocumentFragment();
  let activeRow = null;
  for (let i = 0; i < steps.length; i++) {
    const st = steps[i];
    const row = document.createElement("button");
    row.type = "button";
    row.dataset.step = String(i);
    row.className = "tq-row";
    if (i === activeIdx) {
      row.classList.add("tq-row-active");
      activeRow = row;
    } else if (i < activeIdx) {
      row.classList.add("tq-row-done");
    }
    if (st.dis === 0) {
      row.classList.add("tq-row-goal");
    }

    const idxEl = document.createElement("span");
    idxEl.className = "tq-col-idx";
    idxEl.textContent = String(i);

    const dirEl = document.createElement("span");
    dirEl.className = "tq-col-dir";
    if (i === activeIdx) {
      const dot = document.createElement("span");
      dot.className = "tq-dot";
      dirEl.appendChild(dot);
    }
    dirEl.appendChild(document.createTextNode(st.label));

    row.appendChild(idxEl);
    row.appendChild(dirEl);
    row.appendChild(makeNumCell(st.md));
    row.appendChild(makeNumCell(st.dis));
    row.appendChild(makeNumCell(st.inv));
    frag.appendChild(row);
  }
  tableBodyEl.replaceChildren(frag);
  // Keep only the local step list scrolled to the active row — NEVER call scrollIntoView(),
  // which scrolls ancestor containers including the entire page window on every move!
  if (activeRow) {
    const rowTop = activeRow.offsetTop;
    const rowBottom = rowTop + activeRow.offsetHeight;
    const viewTop = tableBodyEl.scrollTop;
    const viewBottom = viewTop + tableBodyEl.clientHeight;
    if (rowTop < viewTop) {
      tableBodyEl.scrollTop = rowTop;
    } else if (rowBottom > viewBottom) {
      tableBodyEl.scrollTop = rowBottom - tableBodyEl.clientHeight;
    }
  }
}

function applyMove(dir, fromPlayback = false) {
  const blank = findBlank(tiles);
  const next = stepBlank(blank, dir, width);
  if (next < 0) return false;
  tiles = slideTiles(tiles, blank, next);
  movesCount++;
  const m = measureBoard(tiles, width);
  historySteps.push({ label: DIR_LABELS[dir] || dir, tiles: tiles.slice(), ...m });
  if (fromPlayback) {
    solutionIdx++;
  } else {
    solutionMoves = [];
    solutionSteps = [];
    solutionIdx = 0;
    stopPlayback();
    activeTab = "history";
    tabSolution.classList.remove("tq-tab-active");
    tabHistory.classList.add("tq-tab-active");
    rt.set("solveMeta", "Click Solve (IDA*) to compute the optimal path from this position.");
  }
  renderBoard();
  updateMetrics();
  renderStepTable();
  if (m.dis === 0) stopPlayback();
  return true;
}

function generateNew(targetWidth = width) {
  stopPlayback();
  width = Math.max(MIN_WIDTH, Math.min(MAX_WIDTH, targetWidth));
  const t0 = performance.now();
  if (width === 3) {
    const outU64 = new BigUint64Array(wasm.memory.buffer, OUT_OFFSET, 1);
    wasm.generate_3x3(randomSeed64(), OUT_OFFSET, 1n);
    initialTiles = unpack64(outU64[0], 3);
  } else if (width === 4 && typeof wasm.generate_4x4_fast === "function") {
    const outU64 = new BigUint64Array(wasm.memory.buffer, OUT_OFFSET, 1);
    wasm.generate_4x4_fast(randomSeed64(), OUT_OFFSET, 1n);
    initialTiles = unpack64(outU64[0], 4);
  } else {
    // True uniform Lemire (2019) + Johnson & Story (1879) O(1) parity bijection across N*N tiles
    const len = width * width;
    wasm.any_generate(BigInt(width), randomSeed64(), ANY_OFFSET, BigInt(len));
    initialTiles = readAny(len);
  }
  const genUs = Math.max(1, Math.round((performance.now() - t0) * 1000));
  tiles = initialTiles.slice();
  movesCount = 0;
  historySteps = [{ label: "Start", tiles: tiles.slice(), ...measureBoard(tiles, width) }];
  solutionMoves = [];
  solutionSteps = [];
  solutionIdx = 0;
  activeTab = "history";
  tabSolution.classList.remove("tq-tab-active");
  tabHistory.classList.add("tq-tab-active");
  rt.set("solveMeta", `Generated uniformly shuffled solvable ${width}×${width} board in ${genUs} µs.`);
  renderBoard();
  updateMetrics();
  renderStepTable();
}

function solveCurrent() {
  if (!wasm) return;
  const curM = measureBoard(tiles, width);
  if (curM.dis === 0) return;
  stopPlayback();

  const statsU64 = new BigUint64Array(wasm.memory.buffer, STATS_OFFSET, 2);
  statsU64[0] = 0n;
  statsU64[1] = 0n;
  const t0 = performance.now();
  let count = 0;
  let solverLabel = "";

  if (width === 3) {
    const b = pack64(tiles);
    count = wasm.solve_3x3(b, PATH_OFFSET, 128n, STATS_OFFSET, 2n);
    const verified = count <= 128 && wasm.taquin3_verify(b, PATH_OFFSET, 128n, BigInt(count)) === 1;
    if (!verified) {
      rt.set("solveMeta", "3×3 verification failed.");
      return;
    }
    const nodes = Number(statsU64[0]).toLocaleString();
    solverLabel = `Optimal ${count} moves · ${nodes} nodes · IDA*`;
  } else if (width === 4 && wdReady) {
    const b = pack64(tiles);
    count = wasm.solve_4x4_wd(
      b, WD_MAX_NODES,
      HT_KEYS_OFFSET, 65536n,
      HT_IDS_OFFSET, 65536n,
      WD_DIST_OFFSET, 25000n,
      WD_LINK_OFFSET, 200000n,
      PATH_OFFSET, 128n,
      STATS_OFFSET, 2n
    );
    if (count < 0x7ffffffe && count <= 128 && wasm.taquin4_verify(b, PATH_OFFSET, 128n, BigInt(count)) === 1) {
      const nodes = Number(statsU64[0]).toLocaleString();
      solverLabel = `Optimal ${count} moves · ${nodes} nodes · WD+LC IDA*`;
    } else {
      writeAny(tiles);
      count = wasm.any_solve_constructive(
        ANY_OFFSET, 16n, 4n,
        SCRATCH_OFFSET, 512n,
        SUB_PATH_OFFSET, 128n,
        SUB_STATS_OFFSET, 2n,
        PATH_OFFSET, BigInt(PATH_LEN),
        STATS_OFFSET, 2n
      );
      if (count === 0 || count > PATH_LEN) {
        rt.set("solveMeta", "Solver exceeded path buffer.");
        return;
      }
      solverLabel = `Solved in ${count} moves · Layer + Optimal 3×3 (interactive fallback)`;
    }
  } else {
    writeAny(tiles);
    count = wasm.any_solve_constructive(
      ANY_OFFSET,
      BigInt(tiles.length),
      BigInt(width),
      SCRATCH_OFFSET,
      512n,
      SUB_PATH_OFFSET,
      128n,
      SUB_STATS_OFFSET,
      2n,
      PATH_OFFSET,
      BigInt(PATH_LEN),
      STATS_OFFSET,
      2n
    );
    if (count === 0 || count > PATH_LEN) {
      rt.set("solveMeta", "Solver exceeded path buffer.");
      return;
    }
    solverLabel = `Solved in ${count} moves · Layer + Optimal 3×3`;
  }
  const dt = performance.now() - t0;

  const pathU8 = new Uint8Array(wasm.memory.buffer, PATH_OFFSET, count);
  solutionMoves = Array.from(pathU8, (d) => DIRS[d]);
  solutionIdx = 0;

  let sim = tiles.slice();
  solutionSteps = [{ label: "Current", tiles: sim.slice(), ...measureBoard(sim, width) }];
  for (let i = 0; i < solutionMoves.length; i++) {
    const d = solutionMoves[i];
    const blk = findBlank(sim);
    const nxt = stepBlank(blk, d, width);
    sim = slideTiles(sim, blk, nxt);
    solutionSteps.push({
      label: i === solutionMoves.length - 1 ? `${DIR_LABELS[d]} · Goal` : DIR_LABELS[d],
      tiles: sim.slice(),
      ...measureBoard(sim, width)
    });
  }

  rt.set("solveMeta", `${solverLabel} · ${dt.toFixed(2)} ms · al WASM`);
  setActiveTab("solution");
  updateMetrics();
}

boardEl.addEventListener("click", (e) => {
  const btn = e.target.closest("button[data-idx]");
  if (!btn || !wasm) return;
  const idx = Number(btn.dataset.idx);
  const blank = findBlank(tiles);
  const dx = (idx % width) - (blank % width);
  const dy = Math.floor(idx / width) - Math.floor(blank / width);
  if (dx === -1 && dy === 0) applyMove("R");
  else if (dx === 1 && dy === 0) applyMove("L");
  else if (dx === 0 && dy === -1) applyMove("D");
  else if (dx === 0 && dy === 1) applyMove("U");
});

tableBodyEl.addEventListener("click", (e) => {
  const row = e.target.closest("button[data-step]");
  if (!row || !wasm) return;
  const target = Number(row.dataset.step);
  if (Number.isNaN(target) || target < 0) return;
  stopPlayback();
  if (activeTab === "solution" && target < solutionSteps.length) {
    solutionIdx = target;
    tiles = solutionSteps[target].tiles.slice();
    movesCount = target;
    historySteps = solutionSteps.slice(0, target + 1).map((st, idx) => ({
      ...st,
      label: idx === 0 ? "Start" : st.label.replace(" · Goal", "")
    }));
  } else if (activeTab === "history" && target < historySteps.length) {
    tiles = historySteps[target].tiles.slice();
    historySteps = historySteps.slice(0, target + 1);
    movesCount = target;
    solutionMoves = [];
    solutionSteps = [];
    solutionIdx = 0;
    rt.set("solveMeta", target === 0 ? "Rewound to start." : `Rewound to move ${target}.`);
  }
  renderBoard();
  updateMetrics();
  renderStepTable();
});

// Touch / swipe on board (zero page scrolling via { passive: false } + CSS touch-action: none)
let touchX = 0;
let touchY = 0;
let touchT = 0;
boardEl.addEventListener("touchstart", (e) => {
  const t = e.changedTouches[0];
  touchX = t.pageX;
  touchY = t.pageY;
  touchT = Date.now();
  if (e.cancelable) e.preventDefault();
}, { passive: false });

boardEl.addEventListener("touchmove", (e) => {
  if (e.cancelable) e.preventDefault();
}, { passive: false });

boardEl.addEventListener("touchend", (e) => {
  const t = e.changedTouches[0];
  const dx = t.pageX - touchX;
  const dy = t.pageY - touchY;
  if (Date.now() - touchT <= 400) {
    if (Math.abs(dx) >= 24 && Math.abs(dx) > Math.abs(dy)) {
      applyMove(dx < 0 ? "L" : "R");
    } else if (Math.abs(dy) >= 24 && Math.abs(dy) > Math.abs(dx)) {
      applyMove(dy < 0 ? "U" : "D");
    }
  }
  if (e.cancelable) e.preventDefault();
}, { passive: false });

// Keyboard controls (capture phase + preventDefault so arrow keys NEVER scroll the page)
window.addEventListener("keydown", (e) => {
  const map = {
    ArrowLeft: "L", ArrowRight: "R", ArrowUp: "U", ArrowDown: "D",
    a: "L", d: "R", w: "U", s: "D"
  };
  if (e.key === "ArrowLeft" || e.key === "ArrowRight" || e.key === "ArrowUp" || e.key === "ArrowDown") {
    e.preventDefault();
    e.stopPropagation();
  }
  const dir = map[e.key];
  if (dir && wasm && measureBoard(tiles, width).dis > 0) {
    applyMove(dir);
  }
}, { capture: true, passive: false });

tabSolution.addEventListener("click", () => setActiveTab("solution"));
tabHistory.addEventListener("click", () => setActiveTab("history"));
if (toggleHints) {
  toggleHints.checked = false;
  toggleHints.addEventListener("change", () => {
    rt.set("showHints", Boolean(toggleHints.checked));
  });
}
btnSizeDec.addEventListener("click", () => { if (width > MIN_WIDTH) generateNew(width - 1); });
btnSizeInc.addEventListener("click", () => { if (width < MAX_WIDTH) generateNew(width + 1); });
btnNew.addEventListener("click", () => generateNew(width));
btnSolve.addEventListener("click", solveCurrent);
btnStep.addEventListener("click", () => {
  if (solutionIdx < solutionMoves.length) applyMove(solutionMoves[solutionIdx], true);
});
btnPlay.addEventListener("click", () => {
  if (playTimer !== null) {
    stopPlayback();
    return;
  }
  if (solutionIdx >= solutionMoves.length) return;
  btnPlay.textContent = "Pause";
  const delayMs = width === 3 ? 160 : (width <= 5 ? 65 : 22);
  playTimer = setInterval(() => {
    if (solutionIdx >= solutionMoves.length) {
      stopPlayback();
      return;
    }
    applyMove(solutionMoves[solutionIdx], true);
  }, delayMs);
});
btnReset.addEventListener("click", () => {
  stopPlayback();
  tiles = initialTiles.slice();
  movesCount = 0;
  historySteps = [{ label: "Start", tiles: tiles.slice(), ...measureBoard(tiles, width) }];
  solutionMoves = [];
  solutionSteps = [];
  solutionIdx = 0;
  rt.set("solveMeta", "Board reset to initial state.");
  renderBoard();
  updateMetrics();
  renderStepTable();
});

// Boot pure-WASM `al` engine + precompute 24,964-state Walking Distance tables (~1.6 ms)
(async () => {
  try {
    const resp = await fetch("../taquin.wasm");
    if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
    const { instance } = await WebAssembly.instantiate(await resp.arrayBuffer(), {});
    wasm = instance.exports;
    if (typeof wasm.wd_init === "function") {
      const states = wasm.wd_init(
        HT_KEYS_OFFSET, 65536n,
        HT_IDS_OFFSET, 65536n,
        QUEUE_OFFSET, 25000n,
        WD_DIST_OFFSET, 25000n,
        WD_LINK_OFFSET, 200000n,
        WD_CNT_OFFSET, 2n
      );
      wdReady = states === 24964;
    }
    generateNew(3);
  } catch (err) {
    rt.set("statusText", "WASM unavailable");
    rt.set("solveMeta", `Could not load ../taquin.wasm (${err.message}). Serve over HTTP.`);
  }
})();
"""#
}

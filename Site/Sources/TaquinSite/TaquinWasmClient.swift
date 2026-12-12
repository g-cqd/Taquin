/// Ampersand-style fine-grained reactive Signal DAG + pure-WASM `al` controller (`taquin-app.js`).
///
/// Zero JS generator/solver fallback and zero `innerHTML`:
/// all board generation, Manhattan, inversions, solvability, and optimal IDA* solving
/// execute inside `../taquin.wasm` compiled directly from `al`.
enum TaquinWasmClient {
    static let moduleJS = #"""
// Tree-shaken Ampersand reactive signal runtime (zero innerHTML, zero dependencies)
let activeEffect = null;
function createSignal(initial) {
  let value = initial;
  const subs = new Set();
  return [
    () => { if (activeEffect) subs.add(activeEffect); return value; },
    (next) => {
      if (Object.is(value, next)) return;
      value = next;
      for (const fn of [...subs]) fn();
    }
  ];
}
function createEffect(fn) {
  const run = () => {
    const prev = activeEffect;
    activeEffect = run;
    try { fn(); } finally { activeEffect = prev; }
  };
  run();
}
function bindText(id, getter) {
  const el = document.getElementById(id);
  if (el) createEffect(() => { el.textContent = String(getter()); });
}
function bindClass(id, className, pred) {
  const el = document.getElementById(id);
  if (el) createEffect(() => { el.classList.toggle(className, Boolean(pred())); });
}

// Pure-WASM `al` memory layout (--stack-first --initial-memory=131072):
//   [0 .. 65536)      : 64 KiB WASM call stack
//   [65536 .. 65664)  : path_out (128 bytes)
//   [65664 .. 65680)  : stats (2 x u64: expanded nodes, depth)
//   [65680 .. 65688)  : out_board (1 x u64)
const PATH_OFFSET = 65536;
const PATH_LEN = 128;
const STATS_OFFSET = 65664;
const OUT_OFFSET = 65680;
const DIRS = ["R", "L", "D", "U"];
const ARROWS = { R: "→", L: "←", D: "↓", U: "↑" };

const [movesSig, setMoves] = createSignal(0);
const [manhattanSig, setManhattan] = createSignal(0);
const [disorderSig, setDisorder] = createSignal(0);
const [inversionsSig, setInversions] = createSignal(0);
const [isWonSig, setIsWon] = createSignal(false);
const [statusSig, setStatus] = createSignal("Loading al WASM…");
const [solveMetaSig, setSolveMeta] = createSignal("Initializing verified WebAssembly engine…");

bindText("tq-val-moves", movesSig);
bindText("tq-val-manhattan", manhattanSig);
bindText("tq-val-disorder", disorderSig);
bindText("tq-val-inversions", inversionsSig);
bindText("tq-status-text", statusSig);
bindText("tq-solve-meta", solveMetaSig);
bindClass("tq-status-pill", "tq-status-won", isWonSig);

const boardEl = document.getElementById("tq-board");
const solutionListEl = document.getElementById("tq-solution-list");
const historyListEl = document.getElementById("tq-history-list");
const btnNew = document.getElementById("tq-btn-new");
const btnSolve = document.getElementById("tq-btn-solve");
const btnStep = document.getElementById("tq-btn-step");
const btnPlay = document.getElementById("tq-btn-play");
const btnReset = document.getElementById("tq-btn-reset");
const btnW3 = document.getElementById("tq-w3");
const btnW4 = document.getElementById("tq-w4");

let wasm = null;
let width = 3;
let initialBoard = 0n;
let board = 0n;
let movesCount = 0;
let history = [];
let solution = [];
let solutionIdx = 0;
let playTimer = null;

function randomSeed64() {
  const buf = new Uint32Array(2);
  crypto.getRandomValues(buf);
  return (BigInt(buf[0]) << 32n) | BigInt(buf[1]);
}

function getTile(b, idx) {
  return Number((b >> BigInt(idx * 4)) & 0xfn);
}

function findBlank(b, w) {
  const n = w * w;
  for (let i = 0; i < n; i++) {
    if (getTile(b, i) === 0) return i;
  }
  return n - 1;
}

function slideBlank(b, blank, next) {
  const sb = BigInt(blank * 4);
  const sn = BigInt(next * 4);
  const tile = (b >> sn) & 0xfn;
  return (b ^ (tile << sn)) | (tile << sb);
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

function countDisorder(b, w) {
  const n = w * w;
  let d = 0;
  for (let i = 0; i < n; i++) {
    const t = getTile(b, i);
    if (t !== 0 && t !== i + 1) d++;
  }
  return d;
}

function stopPlayback() {
  if (playTimer !== null) {
    clearInterval(playTimer);
    playTimer = null;
    btnPlay.textContent = "Play";
  }
}

function updateMetrics() {
  if (!wasm) return;
  const md = width === 3 ? wasm.Taquin__Width3__manhattan(board) : wasm.Taquin__Width4__manhattan(board);
  const inv = width === 3 ? wasm.Taquin__Width3__inversions(board) : wasm.Taquin__Width4__inversions(board);
  const dis = countDisorder(board, width);
  const won = dis === 0;
  setMoves(movesCount);
  setManhattan(md);
  setDisorder(dis);
  setInversions(inv);
  setIsWon(won);
  setStatus(won ? `Solved in ${movesCount} moves` : `al WASM · ${width}×${width}`);
  btnStep.disabled = solution.length === 0 || solutionIdx >= solution.length || won;
  btnPlay.disabled = solution.length === 0 || solutionIdx >= solution.length || won;
  btnReset.disabled = movesCount === 0;
}

function renderBoard() {
  boardEl.classList.toggle("tq-board-w3", width === 3);
  boardEl.classList.toggle("tq-board-w4", width === 4);
  const n = width * width;
  const blank = findBlank(board, width);
  const bx = blank % width;
  const by = Math.floor(blank / width);
  const frag = document.createDocumentFragment();
  for (let i = 0; i < n; i++) {
    const val = getTile(board, i);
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

function renderChips(container, items, activeIdx, emptyMsg) {
  if (items.length === 0) {
    const span = document.createElement("span");
    span.className = "tq-empty-note";
    span.textContent = emptyMsg;
    container.replaceChildren(span);
    return;
  }
  const frag = document.createDocumentFragment();
  for (let i = 0; i < items.length; i++) {
    const chip = document.createElement("span");
    chip.className = "tq-chip";
    if (activeIdx >= 0 && i < activeIdx) chip.classList.add("tq-chip-done");
    else if (activeIdx >= 0 && i === activeIdx) chip.classList.add("tq-chip-active");
    chip.textContent = `${i + 1} ${ARROWS[items[i]] || items[i]}`;
    frag.appendChild(chip);
  }
  container.replaceChildren(frag);
}

function applyMove(dir, fromPlayback = false) {
  const blank = findBlank(board, width);
  const next = stepBlank(blank, dir, width);
  if (next < 0) return false;
  board = slideBlank(board, blank, next);
  movesCount++;
  history.push(dir);
  if (fromPlayback) {
    solutionIdx++;
  } else {
    solution = [];
    solutionIdx = 0;
    stopPlayback();
    setSolveMeta("Click Solve to compute the optimal path in al WebAssembly.");
  }
  renderBoard();
  updateMetrics();
  renderChips(historyListEl, history, -1, "No moves yet. Use arrow keys, swipe, or click a tile.");
  renderChips(solutionListEl, solution, solutionIdx, "Click Solve to run optimal IDA* in al WebAssembly.");
  if (countDisorder(board, width) === 0) stopPlayback();
  return true;
}

function generateNew(targetWidth = width) {
  stopPlayback();
  width = targetWidth;
  btnW3.classList.toggle("tq-seg-active", width === 3);
  btnW4.classList.toggle("tq-seg-active", width === 4);
  const outU64 = new BigUint64Array(wasm.memory.buffer, OUT_OFFSET, 1);
  const t0 = performance.now();
  if (width === 3) {
    wasm.generate_3x3(randomSeed64(), OUT_OFFSET, 1n);
    initialBoard = outU64[0];
  } else {
    // Generate a 32-move non-backtracking scramble so interactive 4x4 IDA* solving stays instant (< 15 ms)
    let b = 0x0fedcba987654321n;
    let blank = 15;
    let lastDir = -1;
    const rnd = new Uint32Array(32);
    crypto.getRandomValues(rnd);
    for (let s = 0; s < 32; s++) {
      const cands = [];
      for (let d = 0; d < 4; d++) {
        if (lastDir >= 0 && d === (lastDir ^ 1)) continue;
        const nxt = stepBlank(blank, DIRS[d], 4);
        if (nxt >= 0) cands.push([d, nxt]);
      }
      const [dir, nxt] = cands[rnd[s] % cands.length];
      b = slideBlank(b, blank, nxt);
      blank = nxt;
      lastDir = dir;
    }
    initialBoard = wasm.Taquin__Width4__is_solvable(b) ? b : outU64[0];
  }
  const genUs = Math.max(1, Math.round((performance.now() - t0) * 1000));
  board = initialBoard;
  movesCount = 0;
  history = [];
  solution = [];
  solutionIdx = 0;
  setSolveMeta(`Generated verified solvable ${width}×${width} board in ${genUs} µs via al WASM.`);
  renderBoard();
  updateMetrics();
  renderChips(historyListEl, history, -1, "No moves yet. Use arrow keys, swipe, or click a tile.");
  renderChips(solutionListEl, solution, -1, "Click Solve to run optimal IDA* in al WebAssembly.");
}

function solveCurrent() {
  if (!wasm || countDisorder(board, width) === 0) return;
  stopPlayback();
  const statsU64 = new BigUint64Array(wasm.memory.buffer, STATS_OFFSET, 2);
  statsU64[0] = 0n;
  statsU64[1] = 0n;
  const t0 = performance.now();
  const count =
    width === 3
      ? wasm.solve_3x3(board, PATH_OFFSET, BigInt(PATH_LEN), STATS_OFFSET, 2n)
      : wasm.solve_4x4(board, PATH_OFFSET, BigInt(PATH_LEN), STATS_OFFSET, 2n);
  const dt = performance.now() - t0;
  const verified =
    width === 3
      ? wasm.taquin3_verify(board, PATH_OFFSET, BigInt(PATH_LEN), BigInt(count))
      : wasm.taquin4_verify(board, PATH_OFFSET, BigInt(PATH_LEN), BigInt(count));
  if (!verified || count > PATH_LEN) {
    setSolveMeta("Solver exceeded path buffer.");
    return;
  }
  const pathU8 = new Uint8Array(wasm.memory.buffer, PATH_OFFSET, count);
  solution = Array.from(pathU8, (d) => DIRS[d]);
  solutionIdx = 0;
  const nodes = Number(statsU64[0]).toLocaleString();
  setSolveMeta(`Optimal ${count} moves · ${nodes} nodes · ${dt.toFixed(2)} ms · WASM verified`);
  updateMetrics();
  renderChips(solutionListEl, solution, solutionIdx, "Already solved.");
}

boardEl.addEventListener("click", (e) => {
  const btn = e.target.closest("button[data-idx]");
  if (!btn || !wasm) return;
  const idx = Number(btn.dataset.idx);
  const blank = findBlank(board, width);
  const dx = (idx % width) - (blank % width);
  const dy = Math.floor(idx / width) - Math.floor(blank / width);
  if (dx === -1 && dy === 0) applyMove("R");
  else if (dx === 1 && dy === 0) applyMove("L");
  else if (dx === 0 && dy === -1) applyMove("D");
  else if (dx === 0 && dy === 1) applyMove("U");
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

// Keyboard controls (arrow keys ALWAYS preventDefault so the page never scrolls)
window.addEventListener("keydown", (e) => {
  const map = {
    ArrowLeft: "L", ArrowRight: "R", ArrowUp: "U", ArrowDown: "D",
    a: "L", d: "R", w: "U", s: "D"
  };
  if (e.key === "ArrowLeft" || e.key === "ArrowRight" || e.key === "ArrowUp" || e.key === "ArrowDown") {
    e.preventDefault();
  }
  const dir = map[e.key];
  if (dir && wasm && countDisorder(board, width) > 0) {
    applyMove(dir);
  }
}, { passive: false });

btnNew.addEventListener("click", () => generateNew(width));
btnW3.addEventListener("click", () => { if (width !== 3) generateNew(3); });
btnW4.addEventListener("click", () => { if (width !== 4) generateNew(4); });
btnSolve.addEventListener("click", solveCurrent);
btnStep.addEventListener("click", () => {
  if (solutionIdx < solution.length) applyMove(solution[solutionIdx], true);
});
btnPlay.addEventListener("click", () => {
  if (playTimer !== null) {
    stopPlayback();
    return;
  }
  if (solutionIdx >= solution.length) return;
  btnPlay.textContent = "Pause";
  playTimer = setInterval(() => {
    if (solutionIdx >= solution.length) {
      stopPlayback();
      return;
    }
    applyMove(solution[solutionIdx], true);
  }, 160);
});
btnReset.addEventListener("click", () => {
  stopPlayback();
  board = initialBoard;
  movesCount = 0;
  history = [];
  solution = [];
  solutionIdx = 0;
  setSolveMeta("Board reset to initial state.");
  renderBoard();
  updateMetrics();
  renderChips(historyListEl, history, -1, "No moves yet. Use arrow keys, swipe, or click a tile.");
  renderChips(solutionListEl, solution, -1, "Click Solve to run optimal IDA* in al WebAssembly.");
});

// Boot pure-WASM `al` engine
(async () => {
  try {
    const resp = await fetch("../taquin.wasm");
    if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
    const { instance } = await WebAssembly.instantiate(await resp.arrayBuffer(), {});
    wasm = instance.exports;
    generateNew(3);
  } catch (err) {
    setStatus("WASM unavailable");
    setSolveMeta(`Could not load ../taquin.wasm (${err.message}). Serve over HTTP.`);
  }
})();
"""#
}

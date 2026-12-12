const CLEAN=0,CHECK=1,DIRTY=2;
let activeObserver=null,batchDepth=0;
const pendingEffects=new Set();
function trackDep(dep){
  if(!activeObserver)return;
  if(!activeObserver.deps.has(dep)){activeObserver.deps.add(dep);dep.subs.add(activeObserver);}
}
function clearDeps(obs){for(const d of obs.deps)d.subs.delete(obs);obs.deps.clear();}
function markSub(sub,state){
  if(sub.state>=state)return;
  sub.state=state;
  if(sub.isEffect){pendingEffects.add(sub);return;}
  for(const next of sub.subs)markSub(next,CHECK);
}
function flushEffects(){
  if(batchDepth>0)return;
  while(pendingEffects.size>0){
    const q=Array.from(pendingEffects);pendingEffects.clear();
    for(const eff of q){if(!eff.disposed&&shouldUpdate(eff))runEffect(eff);}
  }
}
function shouldUpdate(node){
  if(node.state===CLEAN)return false;
  if(node.state===DIRTY)return true;
  for(const dep of node.deps){
    if(dep.isComputed){
      const prevVer=dep.version;
      updateComputed(dep);
      if(dep.version!==prevVer)return true;
    }
  }
  node.state=CLEAN;
  return false;
}
function updateComputed(node){
  if(!shouldUpdate(node))return;
  const prevObs=activeObserver;
  clearDeps(node);
  activeObserver=node;
  let next;
  try{next=node.fn();}finally{activeObserver=prevObs;}
  node.state=CLEAN;
  if(!Object.is(next,node.value)){
    node.value=next;
    node.version++;
    for(const sub of node.subs)markSub(sub,DIRTY);
  }
}
function runEffect(eff){
  if(eff.disposed)return;
  const prevObs=activeObserver;
  clearDeps(eff);
  activeObserver=eff;
  try{eff.fn();}finally{activeObserver=prevObs;eff.state=CLEAN;}
}
export function signal(initial){
  const node={value:initial,subs:new Set(),version:0,isComputed:false};
  const read=()=>{trackDep(node);return node.value;};
  read.set=(next)=>{
    const val=typeof next==="function"?next(node.value):next;
    if(Object.is(val,node.value))return;
    node.value=val;node.version++;
    for(const sub of node.subs)markSub(sub,DIRTY);
    flushEffects();
  };
  read.peek=()=>node.value;
  return read;
}
export function computed(fn){
  const node={fn,value:undefined,deps:new Set(),subs:new Set(),state:DIRTY,version:0,isComputed:true};
  const read=()=>{updateComputed(node);trackDep(node);return node.value;};
  read.peek=()=>{updateComputed(node);return node.value;};
  return read;
}
export function effect(fn){
  const eff={fn,deps:new Set(),state:DIRTY,isEffect:true,disposed:false};
  runEffect(eff);
  return()=>{eff.disposed=true;clearDeps(eff);pendingEffects.delete(eff);};
}
export function batch(fn){
  batchDepth++;
  try{fn();}finally{batchDepth--;if(batchDepth===0)flushEffects();}
}
export function createRuntime(ctx={}){
  const signals=new Map(),bindings=[],disposers=[],delegated=[];
  function defSignal(id,init){if(!signals.has(id))signals.set(id,signal(init));return signals.get(id);}
  function defDerived(id,fn){const c=computed(fn);signals.set(id,c);return c;}
  function get(id){const s=signals.get(id);return s?s():undefined;}
  function set(id,v){const s=signals.get(id);if(s&&s.set)s.set(v);else defSignal(id,v);}
  function bindText(id,fn){bindings.push({kind:"text",id,fn});}
  function bindAttr(id,name,fn){bindings.push({kind:"attr",id,name,fn});}
  function bindClass(id,cls,fn){bindings.push({kind:"class",id,cls,fn});}
  function start(root=document){
    for(const b of bindings){const els=root.querySelectorAll(`[data-es-b="${CSS.escape(b.id)}"]`);if(!els.length)continue;disposers.push(effect(()=>{const val=b.fn();for(const el of els){if(b.kind==="text"){const t=val==null?"":String(val);if(el.textContent!==t)el.textContent=t;}else if(b.kind==="attr"){if(val==null||val===false)el.removeAttribute(b.name);else el.setAttribute(b.name,val===true?"":String(val));}else if(b.kind==="class"){el.classList.toggle(b.cls,Boolean(val));}}}));}
  }
  function destroy(){for(const d of disposers)d();disposers.length=0;for(const[r,e,f]of delegated)r.removeEventListener(e,f);delegated.length=0;}
  return{defSignal,defDerived,get,set,batch,bindText,bindAttr,bindClass,start,destroy,dispatchMutation:(k,p)=>ctx.dispatchMutation?.(k,p),postWorker:(t,p)=>ctx.postWorker?.(t,p)};
}
export function boot(ctx = {}) {
  const rt = createRuntime(ctx);
  rt.defSignal("moves", 0);
  rt.defSignal("manhattan", 0);
  rt.defSignal("disorder", 1);
  rt.defSignal("inversions", 0);
  rt.defSignal("statusText", "Loading al WASM…");
  rt.defSignal("solveMeta", "Initializing verified WebAssembly engine…");
  rt.defSignal("historyCount", "0 moves");
  rt.defSignal("solutionCount", "Not computed");
  rt.defDerived("wonFlag", () => (rt.get("disorder") <= 0));
  rt.bindText("tq-val-moves", () => rt.get("moves"));
  rt.bindText("tq-val-manhattan", () => rt.get("manhattan"));
  rt.bindText("tq-val-disorder", () => rt.get("disorder"));
  rt.bindText("tq-val-inversions", () => rt.get("inversions"));
  rt.bindText("tq-status-text", () => rt.get("statusText"));
  rt.bindText("tq-solve-meta", () => rt.get("solveMeta"));
  rt.bindText("tq-history-count", () => rt.get("historyCount"));
  rt.bindText("tq-solution-count", () => rt.get("solutionCount"));
  rt.bindClass("tq-status-pill", "tq-status-won", () => Boolean(rt.get("wonFlag")));
  rt.start();
  return rt;
}

const PATH_OFFSET = 65536;
const PATH_LEN = 128;
const STATS_OFFSET = 65664;
const OUT_OFFSET = 65680;
const DIRS = ["R", "L", "D", "U"];
const DIR_LABELS = { R: "→ Right", L: "← Left", D: "↓ Down", U: "↑ Up" };

const rt = boot();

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
let historySteps = [];   // [{ label, board, md, dis, inv }]
let solutionMoves = [];  // ["R", "D", ...]
let solutionSteps = [];  // [{ label, board, md, dis, inv }] starting at index 0 (solve origin)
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

function measureBoard(b, w) {
  const md = w === 3 ? wasm.Taquin__Width3__manhattan(b) : wasm.Taquin__Width4__manhattan(b);
  const inv = w === 3 ? wasm.Taquin__Width3__inversions(b) : wasm.Taquin__Width4__inversions(b);
  const dis = countDisorder(b, w);
  return { md, dis, inv };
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
  const { md, dis, inv } = measureBoard(board, width);
  const won = dis === 0;
  rt.set("moves", movesCount);
  rt.set("manhattan", md);
  rt.set("disorder", dis);
  rt.set("inversions", inv);
  rt.set("historyCount", `${Math.max(0, historySteps.length - 1)} moves`);
  rt.set("solutionCount", solutionMoves.length > 0 ? `${solutionIdx}/${solutionMoves.length} steps` : "Not computed");
  rt.set("statusText", won ? `Solved in ${movesCount} moves` : `al WASM · ${width}×${width}`);
  btnStep.disabled = solutionMoves.length === 0 || solutionIdx >= solutionMoves.length || won;
  btnPlay.disabled = solutionMoves.length === 0 || solutionIdx >= solutionMoves.length || won;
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

function makeBadge(prefix, value) {
  const el = document.createElement("span");
  el.className = "tq-badge";
  if (value === 0) el.classList.add("tq-badge-zero");
  el.textContent = `${prefix} ${value}`;
  return el;
}

function renderTimeline(container, steps, activeIdx, clickable, emptyMsg) {
  if (steps.length === 0) {
    const p = document.createElement("span");
    p.className = "tq-empty-note";
    p.textContent = emptyMsg;
    container.replaceChildren(p);
    return;
  }
  const frag = document.createDocumentFragment();
  let activeRow = null;
  for (let i = 0; i < steps.length; i++) {
    const st = steps[i];
    const row = document.createElement(clickable ? "button" : "div");
    if (clickable) {
      row.type = "button";
      row.dataset.step = String(i);
      row.className = "tq-step tq-step-clickable";
    } else {
      row.className = "tq-step";
    }
    if (i === activeIdx) {
      row.classList.add("tq-step-active");
      activeRow = row;
    } else if (activeIdx >= 0 && i < activeIdx) {
      row.classList.add("tq-step-done");
    }
    if (st.dis === 0) {
      row.classList.add("tq-step-goal");
    }

    const idxEl = document.createElement("span");
    idxEl.className = "tq-step-idx";
    idxEl.textContent = String(i);

    const dirEl = document.createElement("span");
    dirEl.className = "tq-step-dir";
    dirEl.textContent = st.label;

    const badges = document.createElement("span");
    badges.className = "tq-step-badges";
    badges.appendChild(makeBadge("M", st.md));
    badges.appendChild(makeBadge("D", st.dis));
    badges.appendChild(makeBadge("I", st.inv));

    row.appendChild(idxEl);
    row.appendChild(dirEl);
    row.appendChild(badges);
    frag.appendChild(row);
  }
  container.replaceChildren(frag);
  if (activeRow && typeof activeRow.scrollIntoView === "function") {
    activeRow.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }
}

function renderAllTimelines() {
  renderTimeline(
    historyListEl,
    historySteps,
    historySteps.length - 1,
    true,
    "No moves yet."
  );
  renderTimeline(
    solutionListEl,
    solutionSteps,
    solutionIdx,
    true,
    "Click Solve (IDA*) to compute every optimal step with live M / D / I metrics."
  );
}

function applyMove(dir, fromPlayback = false) {
  const blank = findBlank(board, width);
  const next = stepBlank(blank, dir, width);
  if (next < 0) return false;
  board = slideBlank(board, blank, next);
  movesCount++;
  const m = measureBoard(board, width);
  historySteps.push({ label: DIR_LABELS[dir] || dir, board, ...m });
  if (fromPlayback) {
    solutionIdx++;
  } else {
    solutionMoves = [];
    solutionSteps = [];
    solutionIdx = 0;
    stopPlayback();
    rt.set("solveMeta", "Click Solve (IDA*) to compute the optimal path in al WebAssembly.");
  }
  renderBoard();
  updateMetrics();
  renderAllTimelines();
  if (m.dis === 0) stopPlayback();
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
  historySteps = [{ label: "Start", board, ...measureBoard(board, width) }];
  solutionMoves = [];
  solutionSteps = [];
  solutionIdx = 0;
  rt.set("solveMeta", `Generated verified solvable ${width}×${width} board in ${genUs} µs via al WASM.`);
  renderBoard();
  updateMetrics();
  renderAllTimelines();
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
    rt.set("solveMeta", "Solver exceeded path buffer.");
    return;
  }
  const pathU8 = new Uint8Array(wasm.memory.buffer, PATH_OFFSET, count);
  solutionMoves = Array.from(pathU8, (d) => DIRS[d]);
  solutionIdx = 0;

  // Precompute every step's exact WASM Manhattan / Disorder / Inversions so the timeline shows real progress!
  let sim = board;
  solutionSteps = [{ label: "Current", board: sim, ...measureBoard(sim, width) }];
  for (let i = 0; i < solutionMoves.length; i++) {
    const d = solutionMoves[i];
    const blk = findBlank(sim, width);
    const nxt = stepBlank(blk, d, width);
    sim = slideBlank(sim, blk, nxt);
    solutionSteps.push({
      label: i === solutionMoves.length - 1 ? `${DIR_LABELS[d]} · Goal` : DIR_LABELS[d],
      board: sim,
      ...measureBoard(sim, width)
    });
  }

  const nodes = Number(statsU64[0]).toLocaleString();
  rt.set("solveMeta", `Optimal ${count} moves · ${nodes} nodes · ${dt.toFixed(2)} ms · WASM verified`);
  updateMetrics();
  renderAllTimelines();
}

// Click tile to slide into adjacent blank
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

// Click any step in Optimal Path to jump straight to that step!
solutionListEl.addEventListener("click", (e) => {
  const btn = e.target.closest("button[data-step]");
  if (!btn || !wasm) return;
  const target = Number(btn.dataset.step);
  if (Number.isNaN(target) || target < 0 || target >= solutionSteps.length) return;
  stopPlayback();
  solutionIdx = target;
  board = solutionSteps[target].board;
  movesCount = target;
  historySteps = solutionSteps.slice(0, target + 1).map((st, idx) => ({
    ...st,
    label: idx === 0 ? "Start" : st.label.replace(" · Goal", "")
  }));
  renderBoard();
  updateMetrics();
  renderAllTimelines();
});

// Click any step in Your Moves to rewind cleanly to that state!
historyListEl.addEventListener("click", (e) => {
  const btn = e.target.closest("button[data-step]");
  if (!btn || !wasm) return;
  const target = Number(btn.dataset.step);
  if (Number.isNaN(target) || target < 0 || target >= historySteps.length) return;
  stopPlayback();
  board = historySteps[target].board;
  historySteps = historySteps.slice(0, target + 1);
  movesCount = target;
  solutionMoves = [];
  solutionSteps = [];
  solutionIdx = 0;
  rt.set("solveMeta", target === 0 ? "Rewound to start." : `Rewound to move ${target}.`);
  renderBoard();
  updateMetrics();
  renderAllTimelines();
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
  if (solutionIdx < solutionMoves.length) applyMove(solutionMoves[solutionIdx], true);
});
btnPlay.addEventListener("click", () => {
  if (playTimer !== null) {
    stopPlayback();
    return;
  }
  if (solutionIdx >= solutionMoves.length) return;
  btnPlay.textContent = "Pause";
  playTimer = setInterval(() => {
    if (solutionIdx >= solutionMoves.length) {
      stopPlayback();
      return;
    }
    applyMove(solutionMoves[solutionIdx], true);
  }, 180);
});
btnReset.addEventListener("click", () => {
  stopPlayback();
  board = initialBoard;
  movesCount = 0;
  historySteps = [{ label: "Start", board, ...measureBoard(board, width) }];
  solutionMoves = [];
  solutionSteps = [];
  solutionIdx = 0;
  rt.set("solveMeta", "Board reset to initial state.");
  renderBoard();
  updateMetrics();
  renderAllTimelines();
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
    rt.set("statusText", "WASM unavailable");
    rt.set("solveMeta", `Could not load ../taquin.wasm (${err.message}). Serve over HTTP.`);
  }
})();
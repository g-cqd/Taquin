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
  rt.defSignal("disorder", 1);
  rt.defSignal("statusText", "Loading WebAssembly…");
  rt.defSignal("gridLabel", "3×3");
  rt.defSignal("solveMeta", "Click Solve (IDA*) or move tiles with arrows, swipe, or click.");
  rt.defSignal("moves", 0);
  rt.defSignal("manhattan", 0);
  rt.defSignal("inversions", 0);
  rt.defSignal("solutionCount", "—");
  rt.defSignal("historyCount", "0");
  rt.defDerived("wonFlag", () => (rt.get("disorder") <= 0));
  rt.bindClass("tq-status-pill", "tq-status-won", () => Boolean(rt.get("wonFlag")));
  rt.bindText("tq-status-text", () => rt.get("statusText"));
  rt.bindText("tq-grid-label", () => rt.get("gridLabel"));
  rt.bindText("tq-solve-meta", () => rt.get("solveMeta"));
  rt.bindText("tq-val-moves", () => rt.get("moves"));
  rt.bindText("tq-val-manhattan", () => rt.get("manhattan"));
  rt.bindText("tq-val-disorder", () => rt.get("disorder"));
  rt.bindText("tq-val-inversions", () => rt.get("inversions"));
  rt.bindText("tq-solution-count", () => rt.get("solutionCount"));
  rt.bindText("tq-history-count", () => rt.get("historyCount"));
  rt.start();
  return rt;
}
globalThis.__amp = boot();

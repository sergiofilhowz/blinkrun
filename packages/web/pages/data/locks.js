(async () => {
  // Each question is an expression or a body; its text is its name.
  const show = (v) => {
    try {
      if (v instanceof DOMException) return `DOM ${v.name}: ${v.message}`;
      if (v instanceof Error) return `${v.name}: ${v.message}`;
      if (typeof v === "function") return `function ${v.name}`;
      if (v && typeof v === "object") return Object.prototype.toString.call(v) + JSON.stringify(v);
      return typeof v === "string" ? JSON.stringify(v) : typeof v === "bigint" ? `${v}n` : Object.is(v, -0) ? "-0" : String(v);
    } catch { return "unshowable"; }
  };
  const out = {};
  let count = 0;
  const ask = async (f) => {
    const name = `${++count} ${String(f).replace(/^async \(\) => \(?/, "").replace(/\s+/g, " ").slice(0, 70)}`;
    let timer;
    const late = new Promise((_, no) => { timer = setTimeout(() => no(new Error("TIMEOUT")), 4000); });
    try { out[name] = show(await Promise.race([f(), late])); } catch (e) { out[name] = "THROWS " + show(e); }
    clearTimeout(timer);
  };
  await ask(async () => ([String(navigator.locks), navigator.locks === navigator.locks, Object.getOwnPropertyNames(LockManager.prototype).sort().join(), Object.getOwnPropertyNames(Lock.prototype).sort().join(), LockManager.prototype.request.length, LockManager.prototype.query.length]));
  await ask(async () => (navigator.locks.request()));
  await ask(async () => (navigator.locks.request('a')));
  await ask(async () => (navigator.locks.request('a', 1)));
  await ask(async () => (navigator.locks.request('a', {})));
  await ask(async () => (navigator.locks.request('a', {}, 1)));
  await ask(async () => (navigator.locks.request('a', null, () => 1)));
  await ask(async () => (navigator.locks.request('-a', () => 1)));
  await ask(async () => (navigator.locks.request('a', { mode: 'x' }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { steal: true, ifAvailable: true }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { steal: true, mode: 'shared' }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { signal: AbortSignal.abort(), steal: true }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { signal: AbortSignal.abort(), ifAvailable: true }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { signal: AbortSignal.abort() }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { signal: AbortSignal.abort('why') }, () => 1)));
  await ask(async () => (navigator.locks.request('a', { signal: 1 }, () => 1)));
  await ask(async () => (await navigator.locks.request('a', (l) => [String(l), l.name, l.mode, l instanceof Lock])));
  await ask(async () => (await navigator.locks.request('a', { mode: 'shared' }, async (l) => [l.name, l.mode])));
  await ask(async () => { const l = []; const p = navigator.locks.request('b', () => { l.push('in'); return 5 }); l.push('after'); l.push(await p, String(p)); return l });
  await ask(async () => { const e = await navigator.locks.request('b', () => { throw new RangeError('mine') }).catch(e => String(e)); return [e, await navigator.locks.request('b', { ifAvailable: true }, l => l === null)] });
  await ask(async () => { let free; const held = new Promise(d => { free = d }); const l = []; const a = navigator.locks.request('c', () => { l.push('a'); return held }); const b = navigator.locks.request('c', () => { l.push('b') }); const c = navigator.locks.request('c', { mode: 'shared' }, () => { l.push('c') }); const d = navigator.locks.request('c', { mode: 'shared' }, () => { l.push('d') }); l.push(await navigator.locks.request('c', { ifAvailable: true }, (k) => String(k))); const q = await navigator.locks.query(); l.push(q.held.map(h => [h.name, h.mode, typeof h.clientId, h.clientId.length]), q.pending.map(h => [h.name, h.mode]), Object.keys(q).join(), Object.keys(q.held[0]).join(), Object.isFrozen(q.held)); free(); await Promise.all([a, b, c, d]); const r = await navigator.locks.query(); l.push(r.held.length, r.pending.length); return l });
  await ask(async () => { let free; const held = new Promise(d => { free = d }); const l = []; const a = navigator.locks.request('d', () => held).catch(e => l.push('a', `${e.name}: ${e.message}`)); await navigator.locks.request('d', { ifAvailable: true }, () => 1); const b = await navigator.locks.request('d', { steal: true }, (k) => { l.push('stolen', k.name); return 7 }); l.push(b); await a; free(); return l });
  await ask(async () => { let free; const held = new Promise(d => { free = d }); const l = []; const a = navigator.locks.request('e', () => held); const c = new AbortController(); const b = navigator.locks.request('e', { signal: c.signal }, () => l.push('never')).catch(e => l.push(`${e.name}: ${e.message}`)); c.abort(); await b; free(); await a; const d = new AbortController(); const p = navigator.locks.request('e', { signal: d.signal }, async () => { d.abort(); return 'kept' }); l.push(await p); return l });
  await ask(async () => { const l = []; await Promise.all([1, 2, 3].map(i => navigator.locks.request('f', { mode: 'shared' }, async () => { l.push('in' + i); await null; await null; l.push('out' + i) }))); return l });
  await ask(async () => { const l = []; const p = navigator.locks.request('g', () => { l.push('cb') }); queueMicrotask(() => l.push('micro')); setTimeout(() => l.push('timer')); await p; l.push('done'); return l });
  await ask(async () => { const w = new Worker(URL.createObjectURL(new Blob([`onmessage = async () => { postMessage(typeof navigator.locks + String(navigator.locks)); navigator.locks.request('w', () => { postMessage('held'); return new Promise(() => {}) }) }`]))); const l = []; const next = () => new Promise(d => { w.onmessage = (e) => d(e.data) }); let n = next(); w.postMessage(1); l.push(await n); l.push(await next()); l.push(await navigator.locks.request('w', { ifAvailable: true }, k => String(k))); const q = await navigator.locks.query(); l.push(q.held.map(h => h.name)); const p = navigator.locks.request('w', () => 'got'); w.terminate(); l.push(await p); return l });
  await ask(async () => (new LockManager()));
  await ask(async () => (new Lock()));
  return out;
})()

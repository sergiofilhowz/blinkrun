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
  await ask(async () => { globalThis.fails = (f) => { try { const v = f(); return v === undefined ? 'none' : String(v) } catch (e) { return `${e.name}: ${e.message}` } }; return 1 });
  await ask(async () => ([indexedDB.cmp(1, 2), indexedDB.cmp('a', 1), indexedDB.cmp([1], 'z'), indexedDB.cmp([1, 2], [1]), indexedDB.cmp(new Date(5), 7), indexedDB.cmp(new Uint8Array([1, 2]), new Uint8Array([1, 3])), indexedDB.cmp(new ArrayBuffer(1), 'z'), indexedDB.cmp(-0, 0), indexedDB.cmp('\ud800', '\uffff'), indexedDB.cmp(Infinity, -Infinity), indexedDB.cmp([], new Uint8Array(0))]));
  await ask(async () => ([fails(() => indexedDB.cmp(1)), fails(() => indexedDB.cmp({}, 1)), fails(() => indexedDB.cmp(1, null)), fails(() => indexedDB.cmp(NaN, 1)), fails(() => indexedDB.cmp([,], 1)), fails(() => indexedDB.cmp([[]], [undefined])), fails(() => indexedDB.cmp(new Date(NaN), 1)), fails(() => { const a = []; a[0] = a; return indexedDB.cmp(a, 1) }), fails(() => indexedDB.cmp({ get x() { throw 1 } }, 1)), fails(() => indexedDB.cmp([{ }], 1)), fails(() => indexedDB.cmp(Object('a'), 'a'))]));
  await ask(async () => { const r = IDBKeyRange.bound(1, 'b', true); return [String(r), r.lower, r.upper, r.lowerOpen, r.upperOpen, r.includes(1), r.includes(2), r.includes('b'), r.includes([]), JSON.stringify(r)] });
  await ask(async () => ([IDBKeyRange.only(3), IDBKeyRange.lowerBound('a'), IDBKeyRange.upperBound([1], true)].map(r => [r.lower, r.upper, r.lowerOpen, r.upperOpen, r.upper === r.upper])));
  await ask(async () => ([fails(() => IDBKeyRange.only()), fails(() => IDBKeyRange.only({})), fails(() => IDBKeyRange.lowerBound()), fails(() => IDBKeyRange.lowerBound(null)), fails(() => IDBKeyRange.upperBound(NaN)), fails(() => IDBKeyRange.bound(1)), fails(() => IDBKeyRange.bound(2, 1)), fails(() => IDBKeyRange.bound(1, 1, true)), fails(() => IDBKeyRange.bound(1, 1)), fails(() => IDBKeyRange.bound({}, 1)), fails(() => IDBKeyRange.bound(1, {})), fails(() => IDBKeyRange.only(1).includes()), fails(() => IDBKeyRange.only(1).includes({})), fails(() => new IDBKeyRange())]));
  await ask(async () => { const d = new Date(5); const r = IDBKeyRange.only(d); return [r.lower instanceof Date, r.lower === d, r.lower === r.lower, r.upper === r.lower, +r.lower] });
  await ask(async () => { const b = new Uint8Array([1, 2, 3]).subarray(1); const r = IDBKeyRange.only(b); return [String(r.lower), r.lower.byteLength, new Uint8Array(r.lower)[0]] });
  await ask(async () => { globalThis.done = (r) => new Promise((yes, no) => { r.onsuccess = () => yes(r.result); r.onerror = (e) => { e.preventDefault?.(); no(r.error) } }); const r = indexedDB.open('types'); r.onupgradeneeded = () => { r.result.createObjectStore('s'); r.result.createObjectStore('p', { keyPath: 'k.length' }); r.result.createObjectStore('e', { keyPath: '' }) }; globalThis.db = await done(r); return db.version });
  await ask(async () => { const s = db.transaction('s', 'readwrite').objectStore('s'); const l = []; for (const v of [1, 'text', new Date(7), { a: [1, { b: 2 }] }, new Map([[1, new Set([2])]]), new Uint8Array([1, 2]), 10n, null, undefined, /x/g, new Blob(['blob']), new Error('kept')]) { await done(s.put(v, 1)); const g = await done(s.get(1)); l.push(Object.prototype.toString.call(g) + (g instanceof Blob ? g.size : g instanceof Error ? g.message : String(g))) } return l });
  await ask(async () => { const t = db.transaction(['s', 'p', 'e'], 'readwrite'); const p = t.objectStore('p'); const e = t.objectStore('e'); return [await done(p.put({ k: 'four' })), await done(p.put({ k: [1, 2] })), fails(() => p.put({ k: 5 })), await done(e.put('self')), await done(e.put(['a', 1])), fails(() => e.put({})), await done(e.get('self'))] });
  await ask(async () => { const s = db.transaction('s').objectStore('s'); const a = await done(s.getAllRecords({ count: 2 })); const l = [a.length, String(a[0]), a[0].key, a[0].primaryKey, a[0].value, (await done(s.getAllRecords({ query: 'a', direction: 'prev' }))).length, (await done(s.getAllRecords({ query: IDBKeyRange.lowerBound('a'), direction: 'prev', count: 2 }))).map(r => String(r.key)), (await done(s.getAllKeys({ direction: 'prev', count: 1 }))).map(String), (await done(s.getAll({ query: 3 }))).length, fails(() => s.getAllRecords({ direction: 'x' })), fails(() => s.getAllRecords({ query: {} })), fails(() => s.getAllRecords(1))]; return l });
  await ask(async () => { const s = db.transaction('s').objectStore('s'); return [fails(() => s.getAll({ direction: 'x' })), fails(() => s.getAll({ count: -1 })), fails(() => s.getAll({ foo: 1 })), fails(() => s.count(null)), fails(() => s.count(undefined)), fails(() => s.getAll(IDBKeyRange.only(1), 0)), fails(() => s.openCursor(IDBKeyRange.only(1), 'prev')), fails(() => IDBObjectStore.prototype.get.call({}, 1)), fails(() => Object.getOwnPropertyDescriptor(IDBRequest.prototype, 'result').get.call({}))] });
  await ask(async () => (['IDBDatabase', 'IDBTransaction', 'IDBObjectStore', 'IDBIndex', 'IDBCursor', 'IDBCursorWithValue', 'IDBRequest', 'IDBOpenDBRequest', 'IDBFactory', 'IDBKeyRange', 'IDBRecord'].map(n => [n, fails(() => new self[n]()), Object.getPrototypeOf(self[n]).name || 'Function'])));
  await ask(async () => (await new Promise(d => { const w = new Worker(URL.createObjectURL(new Blob([`const r = indexedDB.open('types'); r.onsuccess = () => { const q = r.result.transaction('e').objectStore('e').get('self'); q.onsuccess = () => { postMessage([r.result.version, q.result, String(self.indexedDB)]) } }; r.onerror = () => postMessage(String(r.error))`]))); w.onmessage = (e) => d(e.data) })));
  await ask(async () => { const l = []; const t = db.transaction('s'); const r = t.objectStore('s').get('a'); r.onsuccess = () => { l.push('success'); Promise.resolve().then(() => l.push('micro')) }; t.oncomplete = () => l.push('complete'); setTimeout(() => l.push('timer')); queueMicrotask(() => l.push('m0')); await new Promise(d => t.addEventListener('complete', () => setTimeout(d, 5))); return l.filter(x => x !== 'timer') });
  await ask(async () => { const l = []; const t = db.transaction('s', 'readwrite'); const s = t.objectStore('s'); for (let i = 0; i < 3; i++) s.put(i, 'n').onsuccess = () => l.push(i); s.get('n').onsuccess = (e) => l.push('got ' + e.target.result); s.delete('n').onsuccess = (e) => l.push(String(e.target.result)); s.get('n').onsuccess = (e) => l.push(String(e.target.result)); s.clear().onsuccess = (e) => l.push(String(e.target.result)); s.count().onsuccess = (e) => l.push(e.target.result); await new Promise(d => t.oncomplete = d); return l });
  return out;
})()

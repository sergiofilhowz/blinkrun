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
  await ask(async () => { globalThis.R = await navigator.storage.getDirectory(); globalThis.wipe = async (d = R) => { for await (const k of d.keys()) await d.removeEntry(k, { recursive: true }) }; await wipe(); return [String(R), R.kind, R.name, R.constructor.name, R instanceof FileSystemHandle, await navigator.storage.getDirectory() === R, await R.isSameEntry(await navigator.storage.getDirectory())] });
  await ask(async () => ([Object.getOwnPropertyNames(FileSystemHandle.prototype).join(), Object.getOwnPropertyNames(FileSystemDirectoryHandle.prototype).join(), Object.getOwnPropertyNames(FileSystemFileHandle.prototype).join(), Object.getOwnPropertyNames(FileSystemWritableFileStream.prototype).join(), Object.getPrototypeOf(FileSystemWritableFileStream) === WritableStream, FileSystemDirectoryHandle.prototype[Symbol.asyncIterator] === FileSystemDirectoryHandle.prototype.entries]));
  await ask(async () => { try { new FileSystemHandle() } catch (e) { return String(e) } });
  await ask(async () => { try { new FileSystemWritableFileStream() } catch (e) { return String(e) } });
  await ask(async () => (R.getFileHandle('no')));
  await ask(async () => (R.getDirectoryHandle('no')));
  await ask(async () => (R.getFileHandle()));
  await ask(async () => (R.getFileHandle('')));
  await ask(async () => (R.getFileHandle('.')));
  await ask(async () => (R.getFileHandle('..')));
  await ask(async () => (R.getFileHandle('a/b')));
  await ask(async () => (R.getFileHandle('a\\b', { create: true }).then((h) => h.name)));
  await ask(async () => (R.getFileHandle('a:b*?"<>|', { create: true }).then((h) => h.name)));
  await ask(async () => (R.getFileHandle('x'.repeat(300), { create: true }).then((h) => h.name.length)));
  await ask(async () => (R.getDirectoryHandle('')));
  await ask(async () => (R.getDirectoryHandle('a/b', { create: true })));
  await ask(async () => (R.getFileHandle('one.txt', 5)));
  await ask(async () => { globalThis.F = await R.getFileHandle('one.txt', { create: true }); return [String(F), F.kind, F.name, F.constructor.name, await R.getFileHandle('one.txt') === F, await F.isSameEntry(await R.getFileHandle('one.txt')), await F.isSameEntry(R), await F.isSameEntry(1).catch(String)] });
  await ask(async () => { const f = await F.getFile(); return [String(f), f.name, f.size, f.type, f.webkitRelativePath, Math.abs(f.lastModified - Date.now()) < 60000] });
  await ask(async () => (R.getDirectoryHandle('one.txt')));
  await ask(async () => { globalThis.D = await R.getDirectoryHandle('dir', { create: true }); return [D.kind, D.name, await R.getFileHandle('dir').catch(String), await R.getFileHandle('dir', { create: true }).catch(String)] });
  await ask(async () => { const w = await F.createWritable(); const l = [String(w), w.constructor.name, w instanceof WritableStream, w.locked, w.mode]; l.push(await w.write('hello')); l.push((await F.getFile()).size); l.push(await w.close()); l.push(await (await F.getFile()).text()); return l });
  await ask(async () => { const w = await F.createWritable({ keepExistingData: true }); await w.write({ type: 'write', position: 3, data: 'XY' }); await w.write({ type: 'write', data: new Uint8Array([33]) }); await w.write(new Blob(['?'])); await w.seek(0); await w.write('J'); await w.close(); return (await F.getFile()).text() });
  await ask(async () => { const w = await F.createWritable(); await w.write('ab'); await w.truncate(5); await w.write('c'); await w.seek(9); await w.write('z'); await w.close(); return JSON.stringify(await (await F.getFile()).text()) });
  await ask(async () => { const w = await F.createWritable(); await w.write('0123456789'); await w.truncate(4); await w.write('x'); await w.close(); return (await F.getFile()).text() });
  await ask(async () => { const w = await F.createWritable(); await w.write('lost'); await w.abort(); return [(await (await F.getFile()).text()), await w.write('x').catch(String), await w.close().catch(String)] });
  await ask(async () => { const w = await F.createWritable(); await w.close(); return [await w.write('x').catch(String), await w.close().catch(String), await w.seek(1).catch(String), await w.truncate(1).catch(String)] });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); const l = []; l.push(await w.write({}).catch(String)); return l });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write({ type: 'write' }).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write({ type: 'write', data: null }).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write({ type: 'seek' }).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write({ type: 'truncate' }).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write({ type: 'zz' }).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write().catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write(null).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.write(5).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.seek().catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return w.seek(-1).catch(String) });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return [await w.seek(-1).catch(String), await w.write('a').catch(String)] });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); w.getWriter(); return [await w.write('a').catch(String), await w.seek(1).catch(String), await w.truncate(1).catch(String), w.locked] });
  await ask(async () => { const w = await F.createWritable(); const wr = w.getWriter(); await wr.write('via writer'); await wr.close(); return (await F.getFile()).text() });
  await ask(async () => { const w = await F.createWritable(); await new Response('piped').body.pipeTo(w); return (await F.getFile()).text() });
  await ask(async () => { const a = await F.createWritable(), b = await F.createWritable(); await a.write('first'); await b.write('second'); await b.close(); const mid = await (await F.getFile()).text(); await a.close(); return [mid, await (await F.getFile()).text()] });
  await ask(async () => { const f = await F.getFile(); const w = await F.createWritable(); await w.write('changed'); await w.close(); return [await f.text().catch(String), await (await F.getFile()).text()] });
  await ask(async () => { const w = await F.createWritable(); const l = [await R.removeEntry('one.txt').catch(String), await F.move('x').catch(String)]; await w.abort(); return l });
  await ask(async () => { const a = await F.createWritable({ mode: 'exclusive' }); const l = [await F.createWritable().catch(String), await F.createWritable({ mode: 'exclusive' }).catch(String), (await F.getFile()).size >= 0]; await a.abort(); const b = await F.createWritable(); l.push(await F.createWritable({ mode: 'exclusive' }).catch(String)); await b.abort(); l.push(await F.createWritable({ mode: 'zz' }).catch(String)); return l });
  await ask(async () => { await D.getFileHandle('b.html', { create: true }); await D.getFileHandle('a.txt', { create: true }); await D.getDirectoryHandle('c', { create: true }); const l = []; for await (const [k, h] of D) l.push(k + ' ' + h.kind + ' ' + h.name); for await (const k of D.keys()) l.push(k); for await (const h of D.values()) l.push(h.kind); return l });
  await ask(async () => { const it = D.entries(); const l = [String(it), typeof it.next, typeof it.return, it[Symbol.asyncIterator]() === it, Object.getPrototypeOf(it)[Symbol.toStringTag], Object.getOwnPropertyNames(Object.getPrototypeOf(it)).join()]; await it.next(); l.push(await it.return?.('x'), await it.next()); return l });
  await ask(async () => { const f = await (await D.getFileHandle('b.html')).getFile(); const g = await (await D.getFileHandle('x.JPEG', { create: true })).getFile(); const h = await (await D.getFileHandle('noext', { create: true })).getFile(); return [f.type, g.type, h.type] });
  await ask(async () => (R.removeEntry('dir')));
  await ask(async () => (R.removeEntry('nope')));
  await ask(async () => (R.removeEntry('')));
  await ask(async () => (R.removeEntry()));
  await ask(async () => (R.removeEntry('a/b')));
  await ask(async () => { const c = await D.getDirectoryHandle('c'); const g = await c.getFileHandle('deep', { create: true }); return [await R.resolve(g), await D.resolve(g), await c.resolve(D), await R.resolve(R), await R.resolve(1).catch(String), await D.resolve(F)] });
  await ask(async () => { const g = await D.getFileHandle('a.txt'); const w = await g.createWritable(); await w.write('t'); await w.close(); await D.removeEntry('a.txt'); return [g.name, await g.getFile().catch(String), await g.createWritable().catch(String), await g.isSameEntry(g), await R.resolve(g), await g.queryPermission({ mode: 'readwrite' }), await g.requestPermission(), await D.queryPermission()] });
  await ask(async () => { const g = await D.getFileHandle('a.txt', { create: true }); await g.move('moved.txt'); const l = [g.name, (await g.getFile()).name, await D.getFileHandle('a.txt').catch(String)]; await g.move(R); l.push(g.name, await R.resolve(g)); await g.move(D, 'back.txt'); l.push(await R.resolve(g)); l.push(await g.move().catch(String), await g.move('').catch(String), await g.move('a/b').catch(String), await g.move(1).then(() => g.name, String), await g.move(D, 'c').catch(String)); await D.getFileHandle('there', { create: true }); l.push(await g.move('there').then(() => g.name, String)); return l });
  await ask(async () => { const g = await D.getFileHandle('gone', { create: true }); await g.remove(); return [await D.getFileHandle('gone').catch(String), await g.remove().catch(String), await D.remove().catch(String), typeof D.remove] });
  await ask(async () => { const g = await D.getFileHandle('cl', { create: true }); const c = structuredClone({ g, D }); return [c.g !== g, String(c.g), await c.g.isSameEntry(g), await c.D.isSameEntry(D), c.g.name] });
  await ask(async () => { const c = new MessageChannel(); const p = new Promise((r) => { c.port2.onmessage = (e) => r(e.data) }); c.port1.postMessage([F]); return (await p)[0].name });
  await ask(async () => { const q = indexedDB.open('files' + Math.random()); q.onupgradeneeded = () => q.result.createObjectStore('s'); await new Promise((r) => { q.onsuccess = r }); const t = q.result.transaction('s', 'readwrite'); t.objectStore('s').put(F, 1); const g = t.objectStore('s').get(1); await new Promise((r) => { t.oncomplete = r }); const same = await g.result.isSameEntry(F); q.result.close(); return [String(g.result), same] });
  await ask(async () => { await R.removeEntry('dir', { recursive: true }); return [await D.getFileHandle('x', { create: true }).catch(String), await D.getDirectoryHandle('x').catch(String), await D.keys().next().catch(String), await D.removeEntry('x').catch(String), await R.resolve(D)] });
  await ask(async () => { const w = new Worker(URL.createObjectURL(new Blob([`onmessage = async (e) => { const l = []; const R = await navigator.storage.getDirectory(); const f = await R.getFileHandle('sync', { create: true }); const h = await f.createSyncAccessHandle(); l.push(String(h), h.mode, h.getSize(), h.write(new Uint8Array([1, 2, 3, 4])), h.getSize()); const b = new Uint8Array(8); l.push(h.read(b, { at: 1 }), [...b].join()); l.push(h.write(new Uint8Array([9]), { at: 6 }), h.getSize()); l.push(h.read(b), h.read(b, { at: 0 }), [...b].join()); h.truncate(2); l.push(h.getSize(), h.flush()); l.push(await f.createSyncAccessHandle().catch(String), await f.createWritable().catch(String), await R.removeEntry('sync').catch(String), await f.getFile().then((x) => x.size, String)); l.push(h.write('x').toString()); postMessage(l); }`.replace("h.write('x').toString()", "(() => { try { return h.write('x') } catch (e) { return String(e) } })()")]))); const p = new Promise((r) => { w.onmessage = (e) => r(e.data); w.onerror = (e) => r(e.message) }); w.postMessage(0); return p });
  await ask(async () => { const w = new Worker(URL.createObjectURL(new Blob([`onmessage = async (e) => { const t = (f) => { try { return f() } catch (e) { return String(e) } }; const l = []; const R = await navigator.storage.getDirectory(); const f = await R.getFileHandle('sync2', { create: true }); const h = await f.createSyncAccessHandle(); h.write(new Uint8Array([1, 2, 3])); h.write(new Uint8Array([4])); const b = new Uint8Array(4); l.push(h.read(b, { at: 0 }), [...b].join()); l.push(t(() => h.read()), t(() => h.read({})), t(() => h.truncate(-1)), t(() => h.read(b, { at: -1 })), t(() => h.truncate()), t(() => h.read(new Uint8Array(0)))); h.close(); l.push(t(() => h.close()), t(() => h.getSize()), t(() => h.read(b)), t(() => h.write(b)), t(() => h.flush()), t(() => h.truncate(1))); const m = await f.createSyncAccessHandle({ mode: 'read-only' }); const m2 = await f.createSyncAccessHandle({ mode: 'read-only' }); l.push(m.mode, t(() => m.write(b)), t(() => m.truncate(0)), await f.createSyncAccessHandle({ mode: 'readwrite-unsafe' }).catch(String), await f.createSyncAccessHandle({ mode: 'zz' }).catch(String)); m.close(); m2.close(); const u = await f.createSyncAccessHandle({ mode: 'readwrite-unsafe' }), u2 = await f.createSyncAccessHandle({ mode: 'readwrite-unsafe' }); l.push(u.mode); postMessage(l) }`]))); const p = new Promise((r) => { w.onmessage = (e) => r(e.data); w.onerror = (e) => r(e.message) }); w.postMessage(0); return p });
  await ask(async () => ([typeof FileSystemSyncAccessHandle, 'createSyncAccessHandle' in FileSystemFileHandle.prototype]));
  return out;
})()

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
  await ask(async () => { globalThis.R = await navigator.storage.getDirectory(); for await (const k of R.keys()) await R.removeEntry(k, { recursive: true }); globalThis.D = await R.getDirectoryHandle('dir', { create: true }); globalThis.F = await R.getFileHandle('one.txt', { create: true }); await D.getDirectoryHandle('c', { create: true }); return 1 });
  await ask(async () => { const g = await D.getFileHandle('a.txt', { create: true }); await g.move('moved.txt'); const l = [g.name, (await g.getFile()).name, await D.getFileHandle('a.txt').catch(String)]; await g.move(R); l.push(g.name, await R.resolve(g)); await g.move(D, 'back.txt'); l.push(await R.resolve(g)); l.push(await g.move().catch(String), await g.move('').catch(String), await g.move('a/b').catch(String)); return l });
  await ask(async () => { const g = await D.getFileHandle('m1', { create: true }); const l = [await g.move(1).then(() => g.name, String), await g.move(D, 'c').catch(String), await g.move(null).then(() => g.name, String), await g.move(D, 5).then(() => g.name, String), await g.move({}).then(() => g.name, String)]; await D.getFileHandle('there', { create: true }); l.push(await g.move('there').then(() => g.name, String), await g.move('there').then(() => g.name, String), await g.move(D, '').catch(String)); await D.removeEntry('there'); l.push(await g.move('zz').catch(String)); return l });
  await ask(async () => { const a = await F.createWritable({ mode: 'exclusive' }); const l = [a.mode, await F.createWritable().catch(String), await F.createWritable({ mode: 'exclusive' }).catch(String), (await F.getFile()).size >= 0]; await a.abort(); const b = await F.createWritable(); l.push(await F.createWritable({ mode: 'exclusive' }).catch(String)); await b.abort(); l.push(await F.createWritable({ mode: 'zz' }).catch(String)); return l });
  await ask(async () => { const b = await F.createWritable(); const l = [await F.remove().catch(String)]; await b.close(); await D.getFileHandle('in', { create: true }); const w = await (await D.getFileHandle('in')).createWritable(); l.push(await R.removeEntry('dir').catch(String), await R.removeEntry('dir', { recursive: true }).catch(String)); await w.abort(); l.push(await D.remove().catch(String)); return l });
  await ask(async () => { const X = await R.getDirectoryHandle('x', { create: true }); const x1 = await X.getFileHandle('x1', { create: true }); await X.remove({ recursive: true }); const l = [await X.getFileHandle('x', { create: true }).catch(String), await X.getDirectoryHandle('x').catch(String), await X.getDirectoryHandle('x', { create: true }).catch(String), await X.keys().next().catch(String), await X.removeEntry('x').catch(String), await R.resolve(X), await x1.getFile().catch(String), await x1.createWritable().catch(String)]; await R.getDirectoryHandle('x', { create: true }); l.push(await X.getFileHandle('x1', { create: true }).then(async (h) => [await h.isSameEntry(x1), (await x1.getFile()).size], String)); return l });
  await ask(async () => { const g = await D.getFileHandle('rm', { create: true }); await D.removeEntry('rm'); const w = await g.createWritable().catch(String); if (typeof w === 'string') return w; await w.write('again'); await w.close(); return (await (await D.getFileHandle('rm')).getFile()).text() });
  await ask(async () => { const g = await D.getFileHandle('k', { create: true }); await D.removeEntry('k'); return String(await g.createWritable({ keepExistingData: true }).catch(String)) });
  await ask(async () => { const g = await D.getFileHandle('nd', { create: true }); const w = await g.createWritable(); await w.write('q'); await w.close(); const w2 = await g.createWritable(); await D.removeEntry('nd').catch(String); await w2.abort(); await D.removeEntry('nd'); const f = await D.getFileHandle('nd', { create: true }); return (await f.getFile()).size });
  await ask(async () => { const w = await F.createWritable(); const l = []; l.push(await w.write({ type: 'write', data: 5 }).catch(String), await w.write({ type: 'write', data: 'x', position: 'q' }).catch(String), await w.write({ type: 'write', data: 'x', position: null }).catch(String)); l.push(await w.close().catch(String), await (await F.getFile()).text()); return l });
  await ask(async () => { const w = await F.createWritable(); return [await w.seek(100).catch(String), await w.write('x').catch(String), await w.close().catch(String), (await F.getFile()).size] });
  await ask(async () => { const w = await (await R.getFileHandle('leak', { create: true })).createWritable(); return [await w.write({ type: 'seek', position: -1 }).catch(String), await w.write({ type: 'truncate', size: -1 }).catch(String), await w.write({ type: 'write', data: 'x', position: -1 }).catch(String)] });
  await ask(async () => { const w = await F.createWritable(); await w.write({ type: 'seek' }).catch(String); return [await w.write('x').catch(String), await w.close().catch(String)] });
  await ask(async () => { const w = await F.createWritable(); await w.write({}).catch(String); return [await w.write('x').catch(String), await w.close().catch(String)] });
  await ask(async () => { const w = await F.createWritable(); await w.write(Promise.resolve(1)).catch(String); return [await w.write({ type: 'write', data: {} }).catch(String), await w.write(new Uint16Array([1, 2])).catch(String), await w.write(new Uint8Array([7, 8, 9]).subarray(1)).catch(String), await w.write(new DataView(new ArrayBuffer(2))).catch(String), await w.close(), [...new Uint8Array(await (await F.getFile()).arrayBuffer())].join()] });
  await ask(async () => { const w = await F.createWritable(); const p = w.write('1'); const q = w.write('2'); const r = w.close(); return [await p, await q, await r, await (await F.getFile()).text(), w.locked] });
  await ask(async () => { const rs = new ReadableStream({ start(c) { c.enqueue('a'); c.enqueue(new Uint8Array([98])); c.enqueue({ type: 'write', position: 3, data: 'd' }); c.close() } }); await rs.pipeTo(await F.createWritable()); return JSON.stringify(await (await F.getFile()).text()) });
  await ask(async () => { const rs = new ReadableStream({ start(c) { c.enqueue({}); c.close() } }); return [await rs.pipeTo(await F.createWritable()).catch(String), await (await F.getFile()).text()] });
  await ask(async () => { const e = D.entries(); const v = await e.next(); return [Array.isArray(v.value), v.value.length, v.done, String(await D.values().next().then((x) => x.value)), Object.getPrototypeOf(D.entries()) === Object.getPrototypeOf(D.keys()), D.entries.length] });
  await ask(async () => { const l = []; for await (const k of D.keys()) l.push(k); return l });
  await ask(async () => { const Q = await R.getDirectoryHandle('q', { create: true }); for (const n of ['b', 'a', 'd', 'c']) await Q.getFileHandle(n, { create: true }); for (const n of ['z', 'y']) await Q.getDirectoryHandle(n, { create: true }); const l = []; for await (const k of Q.keys()) l.push(k); return l });
  await ask(async () => { const it = D.keys(); let n = 0; let v; do { v = await it.next(); n++ } while (!v.done); return [n > 1, JSON.stringify(v), JSON.stringify(await it.next())] });
  await ask(async () => { const f = await F.getFile(); await F.move('renamed.md'); const l = [await f.text().catch(String), (await F.getFile()).type]; await F.move('one.txt'); return l });
  await ask(async () => { try { FileSystemHandle.prototype.name } catch (e) { return String(e) } });
  await ask(async () => (FileSystemHandle.prototype.isSameEntry.call({}, F)));
  await ask(async () => (FileSystemDirectoryHandle.prototype.getFileHandle.call(F, 'x')));
  await ask(async () => (F.queryPermission({ mode: 'zz' })));
  await ask(async () => (F.queryPermission(5)));
  await ask(async () => { const w = await F.createWritable(); return [w instanceof FileSystemWritableFileStream, typeof w.getWriter, typeof w.abort, Object.getOwnPropertyDescriptor(FileSystemWritableFileStream.prototype, 'mode').set === undefined, JSON.stringify(Object.keys(w)), await w.close()] });
  await ask(async () => { const w = await F.createWritable(); const l = []; try { FileSystemWritableFileStream.prototype.write.call(new WritableStream(), 'x').then(() => l.push('ok'), (e) => l.push(String(e))) } catch (e) { l.push('sync ' + e) } await new Promise((r) => setTimeout(r, 20)); await w.abort(); return l });
  return out;
})()

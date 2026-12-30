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
  await ask(async () => { globalThis.R = await navigator.storage.getDirectory(); for await (const k of R.keys()) await R.removeEntry(k, { recursive: true }); globalThis.D = await R.getDirectoryHandle('dir', { create: true }); globalThis.F = await R.getFileHandle('one.txt', { create: true }); return 1 });
  await ask(async () => (FileSystemObserver.length + ' ' + Object.getOwnPropertyNames(FileSystemObserver.prototype)));
  await ask(async () => { try { new FileSystemObserver() } catch (e) { return String(e) } });
  await ask(async () => { try { new FileSystemObserver(1) } catch (e) { return String(e) } });
  await ask(async () => { const l = []; globalThis.L = l; globalThis.O = new FileSystemObserver((r, o) => { l.push(r.map((x) => [x.type, x.root.name, x.changedHandle && x.changedHandle.kind + ':' + x.changedHandle.name, x.relativePathComponents, x.relativePathMovedFrom].map((y) => JSON.stringify(y)).join(' ')).join(' | ') + (o === O)) }); return [String(O), await O.observe(R, { recursive: true }), await O.observe().catch(String), await O.observe(1).catch(String), await O.observe(R, 1).catch(String), O.disconnect()] });
  await ask(async () => { L.length = 0; await O.observe(D); const s = (ms) => new Promise((r) => setTimeout(r, ms)); const g = await D.getFileHandle('n', { create: true }); await s(150); const w = await g.createWritable(); await w.write('x'); await s(150); L.push('close'); await w.close(); await s(150); L.push('move'); await g.move('m'); await s(150); L.push('rm'); await D.removeEntry('m'); await s(150); L.push('dir'); const c = await D.getDirectoryHandle('c', { create: true }); await s(150); L.push('deep'); await c.getFileHandle('z', { create: true }); await s(150); L.push('rmdir'); await D.removeEntry('c', { recursive: true }); await s(150); O.disconnect(); return L });
  await ask(async () => { L.length = 0; await O.observe(R, { recursive: true }); const s = (ms) => new Promise((r) => setTimeout(r, ms)); const c = await D.getDirectoryHandle('c', { create: true }); await s(150); L.push('deep'); const z = await c.getFileHandle('z', { create: true }); await s(150); L.push('up'); await z.move(D); await s(150); L.push('rmdir'); await R.removeEntry('dir', { recursive: true }); await s(150); O.disconnect(); return L });
  await ask(async () => { globalThis.D = await R.getDirectoryHandle('dir', { create: true }); L.length = 0; await O.observe(F); const s = (ms) => new Promise((r) => setTimeout(r, ms)); const w = await F.createWritable(); await w.write('x'); await w.close(); await s(150); L.push('other'); await D.getFileHandle('z', { create: true }); await s(150); L.push('mv'); await F.move('two.txt'); await s(150); L.push('rm'); await F.remove(); await s(150); O.disconnect(); return L });
  await ask(async () => { L.length = 0; const s = (ms) => new Promise((r) => setTimeout(r, ms)); await O.observe(D); await R.removeEntry('dir', { recursive: true }); await s(150); O.disconnect(); return [L, await O.observe(D).catch(String)] });
  await ask(async () => { L.length = 0; globalThis.D = await R.getDirectoryHandle('dir', { create: true }); const s = (ms) => new Promise((r) => setTimeout(r, ms)); await O.observe(D); const a = await D.getFileHandle('a', { create: true }); const b = await D.getFileHandle('b', { create: true }); await a.getFile(); await a.move('b'); await s(150); L.push('swap'); const w = await a.createWritable(); await w.write('q'); await w.close(); const w2 = await a.createWritable(); await w2.write('q'); await w2.close(); await s(200); O.disconnect(); return L });
  await ask(async () => (window.showOpenFilePicker()));
  await ask(async () => (window.showSaveFilePicker()));
  await ask(async () => (window.showDirectoryPicker()));
  await ask(async () => (window.showOpenFilePicker(1)));
  await ask(async () => ([showOpenFilePicker.length, showSaveFilePicker.length, showDirectoryPicker.length]));
  return out;
})()

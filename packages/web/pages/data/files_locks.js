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
  // Who may work on a file while something else is under way, and what a write that failed leaves behind.
  const root = await navigator.storage.getDirectory();
  const file = async (name, text = '') => { const h = await root.getFileHandle(name, { create: true }); const w = await h.createWritable(); await w.write(text); await w.close(); return h; };
  const tell = async (p) => { try { const v = await p; return v === undefined ? 'fine' : show(v); } catch (e) { return show(e); } };
  const text = async (h) => (await h.getFile()).text();
  await ask(async () => { const h = await file('a'); const m = h.move('a2'); const l = await tell(h.createWritable()); return [l, await tell(m), h.name]; });
  await ask(async () => { const h = await file('b'); const other = await root.getFileHandle('b'); const m = h.move('b2'); return [await tell(other.createWritable()), await tell(m), await tell(other.getFile()), await tell(other.createWritable({ keepExistingData: true }))]; });
  await ask(async () => { const h = await file('c'); const to = await file('c2', 'there'); const m = h.move('c2'); return [await tell(to.createWritable()), await tell(m)]; });
  await ask(async () => { const h = await file('d'); const r = h.remove(); return [await tell(h.createWritable()), await tell(r), await tell(h.move('d2')), await tell(h.remove())]; });
  await ask(async () => { const h = await file('e'); const r = root.removeEntry('e'); return [await tell(h.createWritable({ keepExistingData: true })), await tell(r), await tell(h.createWritable({ keepExistingData: true }))]; });
  await ask(async () => { const h = await file('f'); const r = h.remove(); const again = await root.getFileHandle('f', { create: true }); const w = await tell(again.createWritable()); return [w, await tell(r), await text(again)]; });
  for (const bad of [{ type: 'write', data: null }, { type: 'write' }, { type: 'seek' }, { type: 'truncate' }]) {
    await ask(async () => { const h = await file('g', 'contents'); const w = await h.createWritable({ mode: 'exclusive' }); await w.write('12345'); const o = [JSON.stringify(bad), await tell(w.write(bad)), await tell(w.write('x')), await tell(w.close()), await text(h)]; const n = await h.createWritable({ mode: 'exclusive' }); await n.close(); return o; });
  }
  await ask(async () => { const h = await file('h', 'contents'); const w = await h.createWritable({ mode: 'exclusive' }); const o = [await tell(w.write(null)), await tell(w.write('x')), await tell(h.createWritable({ mode: 'exclusive' })), await tell(w.close()), await text(h)]; return o; });
  await ask(async () => { const h = await file('i', 'contents'); const w = (await h.createWritable({ mode: 'exclusive' })).getWriter(); const o = [await tell(w.write(null)), await tell(w.write('x')), await text(h)]; await (await h.createWritable({ mode: 'exclusive' })).close(); return o; });
  await ask(async () => { const from = await file('j', 'source'); const blob = await from.getFile(); await root.removeEntry('j'); const h = await file('k'); const w = await h.createWritable(); return [await tell(w.write(blob)), await tell(w.close()), (await h.getFile()).size, await tell(h.createWritable({ mode: 'exclusive' }).then((w) => w.close()))]; });
  await ask(async () => { const from = await file('j', 'source'); const blob = await from.getFile(); await file('j', 'other'); const h = await file('k'); const w = await h.createWritable(); return [await tell(w.write({ type: 'write', data: blob.slice(1) })), await tell(w.close()), (await h.getFile()).size]; });
  await ask(async () => { const from = await file('j', 'source'); const blob = await from.getFile(); await file('j', 'other'); const h = await file('k'); const w = await h.createWritable(); return [await tell(new Blob([blob]).stream().pipeTo(w)), await tell(h.createWritable({ mode: 'exclusive' }).then((w) => w.close()))]; });
  await ask(async () => {
    await file('s', 'some');
    const code = `const show = ${show}; const tell = async (f) => { try { const v = await f(); return v === undefined ? 'fine' : show(v); } catch (e) { return show(e); } };
      (async () => {
        const root = await navigator.storage.getDirectory(), h = await root.getFileHandle('s'), out = [];
        for (const mode of ['read-only', 'readwrite', 'readwrite-unsafe']) {
          const s = await h.createSyncAccessHandle({ mode });
          out.push(mode, await tell(() => s.flush()), await tell(() => s.truncate(9)), await tell(() => s.getSize()), await tell(() => h.move('s2')), await tell(() => h.remove()));
          s.close();
          out.push(await tell(() => s.flush()), await tell(() => s.close()));
        }
        const m = h.move('s2');
        out.push(await tell(() => h.createSyncAccessHandle()), await tell(() => m), await tell(async () => (await h.createSyncAccessHandle()).close()));
        postMessage(out);
      })()`;
    return new Promise((yes) => { new Worker(URL.createObjectURL(new Blob([code]))).onmessage = (e) => yes(e.data); });
  });
  return out;
})()

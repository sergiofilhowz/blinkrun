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
  await ask(async () => {document.cookie='a=1'; document.cookie='b=2; path=/x'; return document.cookie});
  await ask(async () => {document.cookie='a=1; httponly'; document.cookie='__Host-c=1; path=/'; return document.cookie});
  await ask(async () => (document.implementation.createHTMLDocument('').cookie));
  await ask(async () => (await new Promise(d => { const c = document.createElement('canvas'); c.width = 20; c.height = 10; c.getContext('2d').fillRect(0,0,5,5); c.toBlob(b => d([b.type, b.size > 0]), 'image/webp', 0.8) })));
  await ask(async () => (await new Promise(d => { const c = document.createElement('canvas'); c.width = 20; c.height = 10; c.getContext('2d').fillRect(0,0,5,5); c.toBlob(b => d([b.type, b.size > 0]), 'image/jpeg', 0.8) })));
  await ask(async () => (await (async () => { const c = new OffscreenCanvas(5,5); c.getContext('2d'); const b = await c.convertToBlob({type:'image/webp', quality: .5}); return [b.type, b.size>0] })()));
  await ask(async () => (await (async () => { const out = []; for await (const c of new Blob(['hello ', 'world']).stream()) out.push(c.constructor.name, c.length); return out })()));
  await ask(async () => (await (async () => { const s = new Blob(['hello']).stream(); const r = s.getReader({mode:'byob'}); const a = await r.read(new Uint8Array(3)); const b = await r.read(new Uint8Array(3)); const c = await r.read(new Uint8Array(3)); return [a.value.length, b.value.length, c.done, c.value.length] })()));
  await ask(async () => (await (async () => { const r = new Response('abc'); const g = r.body.getReader(); const out = []; for (;;) { const {done, value} = await g.read(); if (done) break; out.push([...value]) } return out })()));
  await ask(async () => ((() => { const d = document.createElement('div'); d.dataset.x = 1; return [Object.keys(d.dataset), Object.keys(document.createElement('div').classList), JSON.stringify(d.dataset)] })()));
  await ask(async () => ((() => { sessionStorage.clear(); sessionStorage.setItem('q', 1); return [Reflect.ownKeys(sessionStorage), Object.keys(sessionStorage)] })()));
  await ask(async () => ((() => { localStorage.clear(); localStorage.setItem('b', '1'); return [Object.keys(localStorage), JSON.stringify(localStorage), Object.entries(localStorage), {...localStorage}, Reflect.ownKeys(localStorage), 'b' in localStorage] })()));
  return out;
})()

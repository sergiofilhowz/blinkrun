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
  // What a page takes from the document of a frame as if it were its own.
  const fr = document.createElement('iframe'); document.body.append(fr); const w = fr.contentWindow; const I = w;
  const text = async (b) => (await new Response(b).text()).replace(/-{4}WebKit\w+|----\w+/g, '--B').slice(0, 160); const type = (b) => new Response(b).headers.get('content-type')?.replace(/boundary=.*/, 'boundary');
  const make = { blob: () => new I.Blob(['abc'], { type: 'x/y' }), file: () => new I.File(['abc'], 'n.txt', { type: 'x/y' }), form: () => { const f = new I.FormData(); f.append('a', '1'); f.append('b', new Blob(['z']), 'q'); return f; }, params: () => new I.URLSearchParams('a=1&b=2'), buffer: () => new I.Uint8Array([65, 66]).buffer, view: () => new I.Uint8Array([65, 66]), stream: () => new I.Response('streamed').body, own: () => new I.ReadableStream({ start(c) { c.enqueue(new TextEncoder().encode('mine')); c.close(); } }) };
  await ask(async () => [await text(make.blob()), type(make.blob())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.blob(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.file()), type(make.file())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.file(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.form()), type(make.form())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.form(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.params()), type(make.params())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.params(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.buffer()), type(make.buffer())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.buffer(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.view()), type(make.view())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.view(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.stream()), type(make.stream())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.stream(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => [await text(make.own()), type(make.own())]);
  await ask(async () => { const r = new Request('/x', { method: 'POST', body: make.own(), duplex: 'half' }); return r.headers.get('content-type')?.replace(/boundary=.*/, 'b') + ' ' + (await r.text()).length; });
  await ask(async () => new Blob([make.blob(), make.file(), make.view(), make.buffer()]).text());
  await ask(async () => new File([make.file()], 'x').text());
  await ask(async () => { const u = URL.createObjectURL(make.blob()); const r = await fetch(u); return r.headers.get('content-type') + ' ' + await r.text(); });
  await ask(async () => new Promise(d => { const r = new FileReader(); r.onload = () => d(r.result); r.readAsText(make.blob()); }));
  await ask(async () => { const f = new FormData(); f.append('a', make.blob()); f.append('b', make.file()); return [...f.values()].map(v => v.constructor.name + v.name + v.size).join(); });
  await ask(async () => { const c = structuredClone({ b: make.blob(), f: make.file() }); return [c.b instanceof Blob, c.f instanceof File, c.b.size, c.f.name].join(); });
  await ask(async () => { const a = new I.Request('/a?b', { method: 'PUT', body: 'hi', headers: { x: 'y' }, mode: 'same-origin', credentials: 'omit', cache: 'no-store', redirect: 'error', referrerPolicy: 'origin' }); const r = new Request(a); return [r.url === a.url, r.method, r.headers.get('x'), r.mode, r.credentials, r.cache, r.redirect, r.referrerPolicy, a.bodyUsed, await r.text()].join(); });
  await ask(async () => { const a = new I.Request('/a?b', { method: 'PUT', body: 'hi' }); const r = new Request(a, { method: 'POST', body: 'other' }); return [r.method, a.bodyUsed, await r.text()].join(); });
  await ask(async () => [...new Headers(new I.Headers({ a: 'b', c: 'd' }))].join(';'));
  await ask(async () => new Request('/x', { headers: new I.Headers({ a: 'b' }) }).headers.get('a'));
  await ask(async () => new URLSearchParams(make.params()).toString());
  await ask(async () => String(new URLSearchParams(make.form()).get('a')));
  await ask(async () => { const c = new I.AbortController(); const s = AbortSignal.any([c.signal]); c.abort('r'); return s.aborted + ' ' + s.reason; });
  await ask(async () => { const c = new I.AbortController(); let n = 0; addEventListener('q', () => n++, { signal: c.signal }); dispatchEvent(new Event('q')); c.abort(); dispatchEvent(new Event('q')); return n; });
  await ask(async () => { const t = new TransformStream(); make.stream().pipeTo(t.writable).catch(() => {}); return new Response(t.readable).text(); });
  await ask(async () => new Promise(d => { const c = new MessageChannel(); const e = new I.MessageChannel(); c.port1.onmessage = m => { m.ports[0].onmessage = x => d('over ' + x.data); e.port1.postMessage('there'); }; c.port2.postMessage(1, [e.port2]); setTimeout(() => d('nothing'), 500); }));
  await ask(async () => new TextDecoder().decode(make.view()) + new TextDecoder().decode(make.buffer()));
  await ask(async () => { const i = document.createElement('input'); i.type = 'file'; const t = new DataTransfer(); t.items.add(make.file()); i.files = t.files; return i.files.length + i.files[0].name; });
  const R = (b = 'hi') => new Request('/a', { method: 'PUT', body: b });
  await ask(async () => { const a = R(); const r = new Request(a, { method: 'POST', body: 'other' }); return [a.bodyUsed, a.body.locked, await a.text().catch(String), await r.text()].join(); });
  await ask(async () => { const a = R(); const r = new Request(a, { body: null }); return [a.bodyUsed, await a.text().catch(String), await r.text()].join(); });
  await ask(async () => { const a = R(); await a.text(); const r = new Request(a, { method: 'POST', body: 'other' }); return [a.bodyUsed, await r.text()].join(); });
  await ask(async () => { const a = R(); await a.text(); const r = new Request(a); return 'made'; });
  await ask(async () => { const a = R(); await a.text(); const r = new Request(a, { method: 'GET' }); return 'made'; });
  await ask(async () => { const a = R(); const r = new Request(a, { method: 'GET' }); return 'made'; });
  await ask(async () => { const a = R(); const b = a.body; const r = new Request(a, { method: 'POST', body: 'other' }); return [a.bodyUsed, b.locked, a.body === b, await r.text()].join(); });
  await ask(async () => { const a = R(); try { new Request(a, { method: 'GET' }); } catch {} const x = a.bodyUsed; try { new Request(a, { mode: 'navigate' }); } catch {} return x + ' ' + a.bodyUsed; });
  await ask(async () => { const a = R(''); const r = new Request(a, { body: 'z' }); return [a.bodyUsed, await r.text()].join(); });
  await ask(async () => { const a = new Request('/a', { method: 'PUT' }); const r = new Request(a, { body: 'z' }); return [a.bodyUsed, await r.text()].join(); });
  await ask(async () => { const r = await fetch(new I.Request('/shared/echo.js')); return [r.status, (await r.text()).length > 9, r instanceof Response] });
  await ask(async () => { const r = await w.fetch(new Request('/shared/echo.js')); return [r.status, (await r.text()).length > 9, r instanceof Response, r instanceof I.Response] });
  return out;
})()

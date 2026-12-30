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
  await ask(async () => (String(caches)));
  await ask(async () => (String(await caches.open('a'))));
  await ask(async () => ((await caches.open('a')) === (await caches.open('a'))));
  await ask(async () => (await caches.has('a')));
  await ask(async () => (await caches.has('none')));
  await ask(async () => { await caches.open('b'); return await caches.keys() });
  await ask(async () => ([await caches.delete('b'), await caches.delete('b'), await caches.keys()]));
  await ask(async () => (Object.getOwnPropertyNames(Cache.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(CacheStorage.prototype).sort().join()));
  await ask(async () => (new Cache()));
  await ask(async () => (new CacheStorage()));
  await ask(async () => (await caches.open()));
  await ask(async () => (await caches.has()));
  await ask(async () => (await caches.match()));
  await ask(async () => { const c = await caches.open('p'); return String(await c.put('/one?q=1#frag', new Response('body one', { status: 201, statusText: 'Made', headers: { 'x-a': 'b', 'content-type': 'text/x' } }))) });
  await ask(async () => { const c = await caches.open('p'); const r = await c.match('/one?q=1'); return [r.status, r.statusText, r.type, r.url, r.ok, r.redirected, [...r.headers], await r.text(), r.bodyUsed] });
  await ask(async () => { const c = await caches.open('p'); const a = await c.match('/one?q=1'), b = await c.match('/one?q=1'); return [a === b, await a.text(), await b.text()] });
  await ask(async () => { const c = await caches.open('p'); return [await c.match('/one'), String(await c.match('/one', { ignoreSearch: true })), String(await c.match('/one?q=1#other'))] });
  await ask(async () => { const c = await caches.open('p'); return [await c.match(new Request('/one?q=1', { method: 'POST' })), String(await c.match(new Request('/one?q=1', { method: 'POST' }), { ignoreMethod: true })), await c.match(new Request('/one?q=1', { method: 'HEAD' }))] });
  await ask(async () => { const c = await caches.open('p'); const k = await c.keys(); return k.map(r => [String(r), r.url, r.method, r.mode, r.destination, r.credentials, r.cache, r.redirect, r.referrer, [...r.headers]]) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/two', new Response('2')); await c.put('/three', new Response('3')); await c.put('/two', new Response('2 again')); return [(await c.keys()).map(r => r.url), await (await c.match('/two')).text(), (await c.matchAll()).length, await Promise.all((await c.matchAll()).map(r => r.text()))] });
  await ask(async () => { const c = await caches.open('p'); return [(await c.keys('/two')).length, (await c.matchAll('/two')).length, (await c.matchAll('/none')).length, (await c.keys('/none')).length] });
  await ask(async () => { const c = await caches.open('p'); return [await c.delete('/two'), await c.delete('/two'), (await c.keys()).length] });
  await ask(async () => { const c = await caches.open('p'); return [Object.isFrozen(await c.keys()), Object.isFrozen(await c.matchAll())] });
  await ask(async () => { const c = await caches.open('p'); await c.put(new Request('/post', { method: 'POST' }), new Response('')) });
  await ask(async () => { const c = await caches.open('p'); await c.put('data:text/plain,x', new Response('')) });
  await ask(async () => { const c = await caches.open('p'); await c.put('http://[', new Response('')) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/x', {}) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/x') });
  await ask(async () => { const c = await caches.open('p'); const r = new Response('x'); await r.text(); await c.put('/x', r) });
  await ask(async () => { const c = await caches.open('p'); const r = new Response('x'); r.body.getReader(); await c.put('/x', r) });
  await ask(async () => { const c = await caches.open('p'); const r = new Response('x'); const p = c.put('/used', r); return [r.bodyUsed, await p.then(String), r.bodyUsed] });
  await ask(async () => { const c = await caches.open('p'); await c.put('/x', new Response(null, { status: 206 })) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/x', new Response('', { headers: { vary: '*' } })) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/x', new Response('', { headers: { vary: 'a, *' } })) });
  await ask(async () => { const c = await caches.open('p'); await c.put('/e', Response.error()); return (await c.match('/e')).type });
  await ask(async () => { const c = await caches.open('p'); await c.put('/n', new Response(null, { status: 204 })); const r = await c.match('/n'); return [r.status, r.body, await r.text()] });
  await ask(async () => { const c = await caches.open('v'); await c.put(new Request('/v', { headers: { 'x-k': '1' } }), new Response('one', { headers: { vary: 'x-k' } })); await c.put(new Request('/v', { headers: { 'x-k': '2' } }), new Response('two', { headers: { vary: 'X-K' } })); const t = async (h, o) => { const r = await c.match(new Request('/v', { headers: h }), o); return r && await r.text() }; return [await t({ 'x-k': '1' }), await t({ 'x-k': '2' }), await t({}), await t({ 'x-k': '3' }, { ignoreVary: true }), (await c.keys()).length, (await c.matchAll('/v')).length, (await c.matchAll('/v', { ignoreVary: true })).length] });
  await ask(async () => { const c = await caches.open('v'); return [await c.delete('/v'), (await c.keys()).length, await c.delete('/v', { ignoreVary: true }), (await c.keys()).length] });
  await ask(async () => { const c = await caches.open('n'); await c.add('/workers/more.js'); const r = await c.match('/workers/more.js'); return [r.status, r.type, r.url, await r.text()] });
  await ask(async () => { const c = await caches.open('n'); return String(await c.addAll(['/workers/more.js', new Request('/workers/part.js')])) + (await c.keys()).map(r => r.url) });
  await ask(async () => { const c = await caches.open('n'); await c.add('/workers/none.js') });
  await ask(async () => { const c = await caches.open('n'); await c.addAll(['/workers/late.js', '/workers/none.js']).catch(() => {}); return (await c.keys()).length });
  await ask(async () => { const c = await caches.open('n'); await c.addAll(['/workers/late.js', '/workers/late.js']) });
  await ask(async () => { const c = await caches.open('n'); await c.addAll('x') });
  await ask(async () => { const c = await caches.open('n'); await c.addAll(5) });
  await ask(async () => { const c = await caches.open('n'); return String(await c.addAll([])) });
  await ask(async () => { const c = await caches.open('n'); await c.add(new Request('/x', { method: 'POST', body: 'x' })) });
  await ask(async () => { const c = await caches.open('n'); await c.add('data:text/plain,x') });
  await ask(async () => { const c = await caches.open('n'); await c.add() });
  await ask(async () => { const c = await caches.open('n'); const l = []; const a = c.match('/workers/more.js').then(() => l.push('match')); const b = c.keys().then(() => l.push('keys')); const d = caches.has('n').then(() => l.push('has')); Promise.resolve().then(() => l.push('micro')); await Promise.all([a, b, d]); return l });
  await ask(async () => { await (await caches.open('m1')).put('/m', new Response('first')); await (await caches.open('m2')).put('/m', new Response('second')); return [await (await caches.match('/m')).text(), await (await caches.match('/m', { cacheName: 'm2' })).text(), await caches.match('/m', { cacheName: 'gone' }), await caches.has('gone'), await caches.match('/unknown')] });
  await ask(async () => { const c = await caches.open('d'); await c.put('/d', new Response('kept')); await caches.delete('d'); const r = await c.match('/d'); return [r && await r.text(), await caches.has('d'), (await caches.keys()).includes('d')] });
  await ask(async () => { const c = await caches.open('bin'); await c.put('/b', new Response(new Blob([new Uint8Array([1, 2, 255])], { type: 'image/x' }))); const r = await c.match('/b'); const b = await r.blob(); return [b.type, b.size, [...new Uint8Array(await b.arrayBuffer())]] });
  await ask(async () => { const c = await caches.open('bin'); const s = new ReadableStream({ start(k) { k.enqueue(new Uint8Array([65, 66])); setTimeout(() => { k.enqueue(new Uint8Array([67])); k.close() }, 5) } }); await c.put('/s', new Response(s)); return await (await c.match('/s')).text() });
  await ask(async () => { const c = await caches.open('bin'); const s = new ReadableStream({ start(k) { k.error(new Error('broken')) } }); await c.put('/s2', new Response(s)) });
  await ask(async () => { const c = await caches.open('bin'); const s = new ReadableStream({ start(k) { k.enqueue('text'); k.close() } }); await c.put('/s3', new Response(s)) });
  await ask(async () => { const c = await caches.open('bin'); const r = await c.match('/b'); const k = r.clone(); return [await r.text(), await k.text()].map(t => t.length) });
  await ask(async () => (await Cache.prototype.match.call({}, '/x')));
  await ask(async () => (Cache.prototype.keys.call({})));
  await ask(async () => { const p = caches.open(Symbol()); return p instanceof Promise && await p.catch(String) });
  await ask(async () => ([typeof window.caches, Object.getOwnPropertyDescriptor(window, 'caches').set === undefined, Object.getOwnPropertyDescriptor(window, 'caches').enumerable]));
  await ask(async () => { const c = await caches.open('nm'); return [c.name, 'name' in c] });
  await ask(async () => { const c = await caches.open('h'); await c.put('/h', await fetch('/workers/more.js')); const r = await c.match('/h'); return [r.url, r.type, r.redirected, await r.text()] });
  await ask(async () => { const c = await caches.open(''); await c.put('/h', new Response('x')); return [await caches.has(''), await c.match('/h').then(r => r.text())] });
  return out;
})()

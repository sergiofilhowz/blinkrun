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
  await ask(async () => (String(navigator.serviceWorker)));
  await ask(async () => ([navigator.serviceWorker.controller, navigator.serviceWorker.oncontrollerchange, navigator.serviceWorker.onmessage, navigator.serviceWorker === navigator.serviceWorker, navigator.serviceWorker.ready === navigator.serviceWorker.ready]));
  await ask(async () => ([await navigator.serviceWorker.getRegistration(), await navigator.serviceWorker.getRegistrations()]));
  await ask(async () => (await navigator.serviceWorker.register()));
  await ask(async () => (await navigator.serviceWorker.register('http://[')));
  await ask(async () => (await navigator.serviceWorker.register('http://127.0.0.1:1/x.js')));
  await ask(async () => (await navigator.serviceWorker.register('data:text/javascript,1')));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow.js', { scope: '/' })));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow.js', { scope: 'http://[' })));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow.js', { scope: 'http://127.0.0.1:1/' })));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow%2f.js')));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow.js', { type: 'x' })));
  await ask(async () => (await navigator.serviceWorker.register('/service/slow.js', { updateViaCache: 'x' })));
  await ask(async () => (await navigator.serviceWorker.register('/service/throws.js')));
  await ask(async () => (await navigator.serviceWorker.register('/service/syntax.js')));
  await ask(async () => (await navigator.serviceWorker.register('/service/inner.html')));
  await ask(async () => ([await navigator.serviceWorker.getRegistration('/service/'), (await navigator.serviceWorker.getRegistrations()).length]));
  await ask(async () => { const l = []; const r = await navigator.serviceWorker.register('/service/refuses.js'); r.addEventListener('updatefound', () => l.push('updatefound')); const w = r.installing; l.push(w.state); w.onstatechange = (e) => l.push([e.type, e.constructor.name, w.state, r.installing === null, e.bubbles, e.cancelable]); await new Promise(d => setTimeout(d, 200)); return [l, r.installing, r.waiting, r.active, (await navigator.serviceWorker.getRegistrations()).length] });
  await ask(async () => { const l = []; const c = navigator.serviceWorker; const r = await c.register('/service/slow.js'); const n = () => ['installing', 'waiting', 'active'].filter(k => r[k]).join(); l.push(n()); r.onupdatefound = (e) => l.push('updatefound ' + e.constructor.name + n()); const w = r.installing; w.onstatechange = () => l.push(w.state + ' ' + n()); await new Promise(d => setTimeout(d, 250)); return [l, String(r), String(w), w.scriptURL, r.scope, r.updateViaCache, w === r.active, r.onupdatefound !== null] });
  await ask(async () => { const c = navigator.serviceWorker; const a = await c.register('/service/slow.js'); const b = await c.getRegistration('/service/any'); const g = await c.getRegistrations(); return [a === b, g[0] === a, g.length, a.active.state, a.active === b.active, await c.getRegistration('/'), a.installing] });
  await ask(async () => { const c = navigator.serviceWorker; const r = await c.getRegistration('/service/'); const w = r.active; const l = []; w.onstatechange = () => l.push(w.state); const u = await r.unregister(); await new Promise(d => setTimeout(d, 50)); return [u, await r.unregister(), await c.getRegistration('/service/'), w.state, l, r.active] });
  await ask(async () => { const c = navigator.serviceWorker; const l = []; c.oncontrollerchange = (e) => l.push([e.type, e.constructor.name, c.controller?.state]); let ready = false; c.ready.then((r) => { ready = true; l.push('ready ' + r.active.state) }); globalThis.reg = await c.register('/service.js'); await new Promise(d => setTimeout(d, 200)); return [l, ready, c.controller, reg.scope, await c.ready === reg] });
  await ask(async () => { globalThis.sw = (code) => new Promise((d) => { const m = new MessageChannel(); m.port1.onmessage = (e) => d(e.data); reg.active.postMessage({ code }, [m.port2]) }); return await sw('happened') });
  await ask(async () => (await sw('[Object.prototype.toString.call(self), String(self.registration), registration.scope, registration.active.state, String(serviceWorker), serviceWorker.state, serviceWorker.scriptURL, serviceWorker === registration.active, String(clients)]')));
  await ask(async () => (await sw('[typeof window, typeof document, typeof XMLHttpRequest, typeof Worker, typeof localStorage, typeof caches, typeof indexedDB, typeof importScripts, typeof WebSocket, typeof URL.createObjectURL, typeof postMessage, typeof close, typeof FileReaderSync, typeof name]')));
  await ask(async () => (await sw('Object.getOwnPropertyNames(ServiceWorkerGlobalScope.prototype).sort().join()')));
  await ask(async () => (await sw('[location.href, navigator.constructor.name, navigator.serviceWorker, isSecureContext, origin, performance.now() > 0]')));
  await ask(async () => (await sw('(async () => { const l = await clients.matchAll(); const m = await clients.matchAll({ includeUncontrolled: true }); const c = m[0]; return [l.length, m.length, String(c), c.url, c.type, c.frameType, c.visibilityState, c.focused, typeof c.id, c.id.length, (await clients.get(c.id))?.url, await clients.get("nothing") === undefined] })()')));
  await ask(async () => { const l = []; navigator.serviceWorker.onmessage = (e) => l.push([e.data, e.constructor.name, e.origin, e.source === reg.active, e.ports.length, e.lastEventId]); await sw('(async () => { const m = await clients.matchAll({ includeUncontrolled: true }); m[0].postMessage({ hello: 1 }); m[0].postMessage("two") })()'); await new Promise(d => setTimeout(d, 50)); return l });
  await ask(async () => { reg.active.postMessage({ plain: 1 }); return (await sw('happened.at(-1)')) });
  await ask(async () => { reg.active.postMessage(() => 1) });
  await ask(async () => { reg.active.postMessage() });
  await ask(async () => { const l = []; navigator.serviceWorker.addEventListener('controllerchange', () => l.push('change ' + navigator.serviceWorker.controller.state), { once: true }); await sw('clients.claim()'); await new Promise(d => setTimeout(d, 50)); return [l, navigator.serviceWorker.controller === reg.active, String(navigator.serviceWorker.controller)] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/made" ? new Response("from the worker", { status: 203, statusText: "Made", headers: { "x-a": "b", "content-type": "text/x" } }) : undefined)'); const r = await fetch('/made'); return [r.status, r.statusText, r.type, r.url, r.redirected, [...r.headers], await r.text()] });
  await ask(async () => { const r = await fetch('/workers/more.js'); return [r.status, r.type, r.url, await r.text(), await sw('happened.at(-1)')] });
  await ask(async () => { await sw('void (answer = (e, path) => { if (path.startsWith("/look")) { const q = e.request; return (async () => new Response(JSON.stringify([q.url, q.method, q.mode, q.destination, q.credentials, q.redirect, q.referrer, q.referrerPolicy, q.keepalive, [...q.headers].filter(([k]) => !/^sec-ch|user-agent/.test(k)), await q.text(), e.clientId.length, e.resultingClientId, e.replacesClientId, e.constructor.name, e.cancelable, e.isReload, typeof e.preloadResponse, String(await e.preloadResponse), typeof e.handled])))() } })'); return await (await fetch('/look?1#frag', { method: 'POST', body: 'text', headers: { 'x-mine': 'yes' } })).json() });
  await ask(async () => (await (await fetch('/look')).json()));
  await ask(async () => (await (await fetch('/look', { credentials: 'include', cache: 'no-store', mode: 'same-origin', redirect: 'manual', referrer: '', keepalive: true })).json()));
  await ask(async () => { const x = new XMLHttpRequest(); x.open('GET', '/look/xhr'); x.send(); await new Promise(d => x.onload = d); return [JSON.parse(x.responseText), x.status, x.responseURL] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/one" ? Promise.reject(new Error("no")) : path === "/two" ? Response.error() : path === "/three" ? "text" : path === "/four" ? new Promise(() => {}) : undefined)'); const t = (u) => fetch(u).then(String, (e) => `${e.name}: ${e.message}`); return [await t('/one'), await t('/two'), await t('/three')] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/used" ? (async () => { const r = new Response("x"); await r.text(); return r })() : path === "/late" ? (setTimeout(() => { try { e.respondWith(new Response("late")) } catch (x) { self.lateError = String(x) } }), undefined) : path === "/twice" ? (e.respondWith(new Response("first")), new Response("second")) : undefined)'); const t = (u) => fetch(u).then(async (r) => r.status + await r.text(), (e) => `${e.name}: ${e.message}`); return [await t('/used'), await t('/twice'), await t('/late'), await sw('lateError')] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/passed" ? fetch("/workers/more.js") : path === "/copy" ? fetch(e.request) : undefined)'); const r = await fetch('/passed'); return [r.status, r.url, r.type, r.redirected, await r.text(), await fetch('/copy').catch(String)] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/stream" ? new Response(new ReadableStream({ start(c) { c.enqueue(new TextEncoder().encode("a")); setTimeout(() => { c.enqueue(new TextEncoder().encode("b")); c.close() }, 5) } })) : undefined)'); const r = await fetch('/stream'); return await r.text() });
  await ask(async () => { await sw('caches.open("k").then((c) => c.put("/kept", new Response("kept", { headers: { "content-type": "text/plain" } })))'); await sw('void (answer = (e) => caches.match(e.request).then((r) => r || fetch(e.request)))'); return [await (await fetch('/kept')).text(), await (await fetch('/workers/part.js')).text(), await (await caches.match('/kept')).text()] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/p.png" ? new Response("not a picture") : path === "/s.js" ? new Response("window.fromWorker = document.currentScript.src", { headers: { "content-type": "text/javascript" } }) : path === "/c.css" ? new Response("p { color: rgb(1, 2, 3) }", { headers: { "content-type": "text/css" } }) : undefined)'); const s = document.createElement('script'); s.src = '/s.js'; document.head.append(s); await new Promise(d => { s.onload = d; s.onerror = d }); const c = document.createElement('link'); c.rel = 'stylesheet'; c.href = '/c.css'; document.head.append(c); await new Promise(d => { c.onload = d; c.onerror = d }); return [window.fromWorker, getComputedStyle(document.querySelector('p')).color] });
  await ask(async () => { await sw('void (answer = () => undefined)'); return String(await sw('happened.length > 5')) });
  await ask(async () => (await sw('(() => { try { new FetchEvent("fetch") } catch (e) { return String(e) } })()')));
  await ask(async () => (await sw('(() => { try { new FetchEvent("fetch", {}) } catch (e) { return String(e) } })()')));
  await ask(async () => (await sw('(() => { const e = new ExtendableEvent("x"); try { e.waitUntil(1) } catch (x) { return [e.type, String(x)] } })()')));
  await ask(async () => (await sw('(() => { const e = new FetchEvent("fetch", { request: new Request("/x"), clientId: "c" }); try { e.respondWith(1) } catch (x) { return [e.request.url, e.clientId, String(x)] } })()')));
  await ask(async () => (await sw('(() => { const e = new ExtendableMessageEvent("message", { data: 1, origin: "o", lastEventId: "l" }); return [e.data, e.origin, e.lastEventId, e.source, e.ports.length] })()')));
  await ask(async () => (await sw('[typeof registration.navigationPreload, String(registration.navigationPreload)]')));
  await ask(async () => (await sw('registration.navigationPreload.getState()')));
  await ask(async () => (await sw('(async () => { await registration.navigationPreload.enable(); await registration.navigationPreload.setHeaderValue("v"); const a = await registration.navigationPreload.getState(); await registration.navigationPreload.disable(); return [a, await registration.navigationPreload.getState()] })()')));
  await ask(async () => (await sw('String(await skipWaiting())')));
  await ask(async () => (await sw('importScripts("/workers/late.js")')));
  await ask(async () => (await sw('(async () => { const r = await registration.unregister(); return [r, registration.active?.state] })()')));
  await ask(async () => { const c = navigator.serviceWorker; const r = await c.register('/service/module.js', { type: 'module', scope: '/service/m/' }); const w = r.installing ?? r.waiting ?? r.active; if (w.state !== 'activated') await new Promise(d => w.onstatechange = () => w.state === 'activated' && d()); const got = new Promise(d => c.onmessage = (e) => d(e.data)); w.postMessage(1); return [await got, r.scope] });
  await ask(async () => { const c = navigator.serviceWorker; const r = await c.register('/service/helped.js', { scope: '/service/h/' }); const w = r.installing ?? r.waiting ?? r.active; if (w.state !== 'activated') await new Promise(d => w.onstatechange = () => w.state === 'activated' && d()); const got = new Promise(d => c.onmessage = (e) => d(e.data)); w.postMessage(1); return await got });
  await ask(async () => (new ServiceWorker()));
  await ask(async () => ([Object.getOwnPropertyNames(ServiceWorkerContainer.prototype).sort().join(), Object.getOwnPropertyNames(ServiceWorkerRegistration.prototype).sort().join(), Object.getOwnPropertyNames(ServiceWorker.prototype).sort().join()]));
  return out;
})()

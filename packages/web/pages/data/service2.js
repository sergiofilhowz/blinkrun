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
  await ask(async () => { globalThis.reg = await navigator.serviceWorker.register('/service.js'); globalThis.sw = (code) => new Promise((d) => { const m = new MessageChannel(); m.port1.onmessage = (e) => d(e.data); (reg.active ?? reg.waiting ?? reg.installing).postMessage({ code }, [m.port2]) }); await navigator.serviceWorker.ready; await sw('clients.claim()'); await new Promise(d => setTimeout(d, 50)); return [navigator.serviceWorker.controller?.state, reg.active.state] });
  await ask(async () => { await sw('void (answer = (e, path) => { if (path === "/twice") { e.respondWith(new Response("a")); try { e.respondWith(new Response("b")) } catch (x) { self.said = String(x) } } if (path === "/wait") { e.respondWith(new Response("w")); Promise.resolve().then(() => { try { e.waitUntil(Promise.resolve()); self.said = "fine" } catch (x) { self.said = String(x) } }); setTimeout(() => { try { e.waitUntil(1) } catch (x) { self.later = String(x) } }, 60) } })'); const a = await (await fetch('/twice')).text(); const b = await sw('said'); const c = await (await fetch('/wait')).text(); await new Promise(d => setTimeout(d, 120)); return [a, b, c, await sw('said'), await sw('later')] });
  await ask(async () => { await sw('void (answer = (e, path) => { if (path.startsWith("/handled")) { e.handled.then((v) => { self.said = "handled " + v }, (x) => { self.said = "failed " + x }); if (path === "/handled/1") return new Response("x"); if (path === "/handled/2") return Promise.reject(1) } })'); const t = async (u) => { await fetch(u).catch(() => 0); await new Promise(d => setTimeout(d, 20)); return await sw('said') }; return [await t('/handled/1'), await t('/handled/2'), await t('/handled/../workers/more.js')] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/body" ? (async () => { const q = e.request; const c = q.clone(); return new Response([await q.text(), await c.text(), q.bodyUsed, q.body !== null].join()) })() : undefined)'); const f = new FormData(); f.append('a', 'b'); const one = await (await fetch('/body', { method: 'POST', body: 'text' })).text(); const two = await (await fetch('/body', { method: 'POST', body: new Uint8Array([104, 105]) })).text(); const three = await (await fetch('/body', { method: 'POST', body: f })).text(); return [one, two, /name="a"/.test(three)] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/abort" ? new Promise((d) => { e.request.signal.addEventListener("abort", () => { self.said = "aborted" }) }) : undefined)'); const c = new AbortController(); const p = fetch('/abort', { signal: c.signal }).catch(String); await new Promise(d => setTimeout(d, 30)); c.abort(); const r = await p; await new Promise(d => setTimeout(d, 30)); return [r, await sw('self.said')] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/redirected" ? fetch("/made").then(() => Response.redirect("/workers/more.js")) : path === "/made" ? new Response("m") : undefined)'); const r = await fetch('/redirected').catch(String); return [String(r), r.status, r.redirected, r.url, r.type] });
  await ask(async () => (await sw('clients.openWindow("/x")')));
  await ask(async () => (await sw('(async () => { const [c] = await clients.matchAll(); return [c.visibilityState, c.focused, JSON.stringify(c.ancestorOrigins)] })()')));
  await ask(async () => (await sw('(async () => { const [c] = await clients.matchAll(); return await c.focus() })()')));
  await ask(async () => (await sw('(async () => { const [c] = await clients.matchAll(); return await c.navigate("http://[") })()')));
  await ask(async () => (await sw('(async () => { const [c] = await clients.matchAll(); return c.postMessage() })()')));
  await ask(async () => (await sw('(async () => { const [c] = await clients.matchAll(); return c.postMessage(() => 1) })()')));
  await ask(async () => (await sw('clients.matchAll({ type: "x" })')));
  await ask(async () => (await sw('(async () => { const a = await clients.matchAll(); return [Object.isFrozen(a), Array.isArray(a), a[0] === (await clients.matchAll())[0]] })()')));
  await ask(async () => (await sw('[clients === self.clients, registration === self.registration, serviceWorker === self.serviceWorker, typeof skipWaiting, "onfetch" in self, onfetch, "oninstall" in self, "onactivate" in self, "onmessage" in self, "onpush" in self, "onsync" in self]')));
  await ask(async () => (await sw('(() => { try { return String(new Client()) } catch (e) { return String(e) } })()')));
  await ask(async () => (await sw('(() => { const e = new ExtendableEvent("x", { bubbles: true, cancelable: true }); return [e.type, e.bubbles, e.cancelable, String(e), e.isTrusted] })()')));
  await ask(async () => (await sw('(() => { const e = new FetchEvent("y", { request: new Request("/q"), clientId: "c", resultingClientId: "r" }); return [e.type, e.request.url, e.clientId, e.resultingClientId, e.isReload, String(e.preloadResponse), String(e.handled)] })()')));
  await ask(async () => (await sw('(() => { try { return String(new InstallEvent("install").addRoutes({ condition: { requestMethod: "GET" }, source: "network" })) } catch (e) { return String(e) } })()')));
  await ask(async () => (await sw('new InstallEvent("install").addRoutes({ condition: { requestMethod: "GET" }, source: "network" })')));
  await ask(async () => (await sw('(async () => { const o = new URL(location); try { const r = await fetch("/workers/more.js"); return [r.status, r.type] } catch (e) { return String(e) } })()')));
  await ask(async () => (await sw('(async () => { const r = new Request("/x", { mode: "same-origin" }); return [r.destination, r.mode, r.referrer, (await fetch(r).catch(String)).status ?? "failed"] })()')));
  await ask(async () => (await sw('new Promise((d) => { const c = new BroadcastChannel("k"); c.onmessage = (e) => d(e.data); c.postMessage("own"); setTimeout(() => d("nothing"), 30) })')));
  await ask(async () => { const got = []; const c = new BroadcastChannel('two'); c.onmessage = (e) => got.push(e.data); const w = sw('new Promise((d) => { const c = new BroadcastChannel("two"); c.onmessage = (e) => { c.postMessage("back " + e.data); d("heard " + e.data) } })'); await new Promise(d => setTimeout(d, 30)); c.postMessage('hi'); const r = await w; await new Promise(d => setTimeout(d, 30)); return [r, got] });
  await ask(async () => { const r = await navigator.serviceWorker.register('/service.js', { scope: '/deep/' }); const all = await navigator.serviceWorker.getRegistrations(); const one = await navigator.serviceWorker.getRegistration('/deep/x'); return [r === reg, all.length, one === r, (await navigator.serviceWorker.getRegistration('/dee')) === reg, all.map((x) => x.scope), await r.unregister()] });
  await ask(async () => (await navigator.serviceWorker.getRegistration('http://127.0.0.1:1/')));
  await ask(async () => (await navigator.serviceWorker.getRegistration('http://[')));
  await ask(async () => { const r = await navigator.serviceWorker.register('/service/slow.js', { scope: '/service/u/' }); const w = r.installing; const early = await r.navigationPreload.getState().catch(e => `${e.name}: ${e.message}`); const on = await r.navigationPreload.enable().catch(e => `${e.name}: ${e.message}`); const header = await r.navigationPreload.setHeaderValue('x').catch(e => `${e.name}: ${e.message}`); await r.unregister(); const gone = await r.update().catch(e => `${e.name}: ${e.message}`); return [early, on, header, gone, w.state] });
  await ask(async () => { const w = reg.active; w.postMessage(1); w.postMessage('x', []); try { w.postMessage(1, [1]) } catch (e) { return String(e) } });
  await ask(async () => { const b = new ArrayBuffer(4); const m = new MessageChannel(); const got = new Promise(d => m.port1.onmessage = (e) => d(e.data)); const p = new Promise(d => navigator.serviceWorker.onmessage = (e) => d([e.data.byteLength, e.origin])); await sw('void addEventListener("message", (e) => { if (e.data instanceof ArrayBuffer) e.source.postMessage(e.data, [e.data]) }, { once: false })'); reg.active.postMessage(b, [b]); return [b.byteLength, await p] });
  await ask(async () => { const r = await navigator.serviceWorker.register('/service/routes.js', { scope: '/service/r/' }); const w = r.installing; await new Promise(d => { w.onstatechange = () => w.state === 'activated' && d() }); const got = new Promise(d => navigator.serviceWorker.onmessage = (e) => d(e.data)); w.postMessage(1); return (await got).said });
  await ask(async () => { const r = await navigator.serviceWorker.getRegistration('/service/r/'); const f = document.createElement('iframe'); f.src = '/service/r/page'; const told = new Promise(d => onmessage = (e) => d(e.data)); document.body.append(f); const l = await told; const got = new Promise(d => navigator.serviceWorker.onmessage = (e) => d(e.data)); r.active.postMessage(1); l.push((await got).seen); f.remove(); return l });
  await ask(async () => { const r = await navigator.serviceWorker.register('/service/pages.js', { scope: '/service/p/' }); globalThis.pages = r; const w = r.installing; await new Promise(d => { w.onstatechange = () => w.state === 'activated' && d() }); const f = document.createElement('iframe'); f.src = '/service/p/made?1#x'; globalThis.told = () => new Promise(d => onmessage = (e) => d(e.data)); const got = told(); document.body.append(f); globalThis.f = f; return await got });
  await ask(async () => { globalThis.tell = (m) => new Promise(d => { navigator.serviceWorker.onmessage = (e) => d(e.data); pages.active.postMessage(m) }); return await tell('log') });
  await ask(async () => { const got = told(); f.contentWindow.postMessage('reload', '*'); const r = await got; return [r[0], r[2], await tell('log')] });
  await ask(async () => (await tell('clients')));
  await ask(async () => { const got = told(); f.contentWindow.postMessage('say', '*'); return await got });
  await ask(async () => { f.src = '/service/p/part'; await new Promise(d => f.onload = d); const a = await tell('log'); const got = told(); f.src = '/service/p/made'; await got; f.src = '/service/p/fails'; await new Promise(d => f.onload = d); return [a, await tell('log')] });
  await ask(async () => { const c = new BroadcastChannel('pages'); const got = new Promise(d => c.onmessage = (e) => d(e.data)); c.postMessage('x'); return await got });
  await ask(async () => { const got = told(); f.src = '/service/p/made2'; await got; const w = pages.active; const u = await pages.unregister(); const l = [u, w.state, pages.active?.state, await navigator.serviceWorker.getRegistration('/service/p/') === reg]; f.remove(); await new Promise(d => setTimeout(d, 60)); return [...l, w.state, pages.active] });
  await ask(async () => { await sw('void (answer = (e, path) => path === "/w.js" ? new Response("postMessage([location.href, typeof fetch]); fetch(\\"/from-worker\\").then((r) => r.text()).then(postMessage)", { headers: { "content-type": "text/javascript" } }) : path === "/from-worker" ? new Response("seen") : undefined)'); const w = new Worker('/w.js'); const l = []; return await new Promise(d => { w.onmessage = (e) => { l.push(e.data); if (l.length === 2) d(l) }; w.onerror = () => d('error') }) });
  await ask(async () => { const w = reg.active; const l = []; w.onstatechange = () => l.push(w.state); const u = await reg.unregister(); await new Promise(d => setTimeout(d, 40)); return [u, w.state, l, reg.active?.state, navigator.serviceWorker.controller?.state, await navigator.serviceWorker.getRegistration()] });
  return out;
})()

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
  await ask(async () => ([typeof SharedWorker, SharedWorker.length, SharedWorker.name, Object.getOwnPropertyNames(SharedWorker.prototype).sort().join()]));
  await ask(async () => (new SharedWorker()));
  await ask(async () => (SharedWorker('/shared/echo.js')));
  await ask(async () => (new SharedWorker('http://[')));
  await ask(async () => (new SharedWorker('http://other.test/x.js')));
  await ask(async () => (new SharedWorker('/shared/echo.js', { type: 'x' })));
  await ask(async () => (new SharedWorker('/shared/echo.js', { credentials: 'x' })));
  await ask(async () => { const w = new SharedWorker('/shared/echo.js', 'first'); globalThis.w = w; globalThis.tell = (w, m) => new Promise(d => { w.port.onmessage = (e) => d(e.data); w.port.postMessage(m) }); return [String(w), String(w.port), w.port === w.port, w.onerror, w instanceof EventTarget] });
  await ask(async () => (await tell(w, 'count')));
  await ask(async () => (await tell(w, 'event')));
  await ask(async () => (await tell(w, 'name')));
  await ask(async () => { const x = new SharedWorker('/shared/echo.js', 'first'); const r = [await tell(x, 'count'), x.port === w.port, x === w]; globalThis.x = x; return r });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js', { name: 'second' }); return [await tell(y, 'count'), await tell(y, 'name')] });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js'); return [await tell(y, 'count'), await tell(y, 'name')] });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js?1', 'first'); return [await tell(y, 'count'), await tell(y, 'name')] });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js#a', 'first'); return [await tell(y, 'count'), await tell(y, 'location.href')] });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js', 'first'); const l = []; w.port.onmessage = (e) => l.push('w ' + e.data); x.port.onmessage = (e) => l.push('x ' + e.data); y.port.onmessage = (e) => l.push('y ' + e.data); y.port.postMessage({ all: 'hear' }); await new Promise(d => setTimeout(d, 100)); return l.sort() });
  await ask(async () => (await tell(w, '[typeof window, typeof document, typeof importScripts, typeof XMLHttpRequest, typeof WebSocket, typeof Worker, typeof SharedWorker, typeof indexedDB, typeof caches, typeof postMessage, typeof close, typeof requestAnimationFrame, typeof localStorage, typeof FileReaderSync, typeof OffscreenCanvas, typeof navigator.serviceWorker, typeof Notification, typeof WebTransport, typeof RTCPeerConnection].join()')));
  await ask(async () => (await tell(w, '[String(self), self.constructor.name, Object.getPrototypeOf(SharedWorkerGlobalScope).name, location.href, String(location), navigator.constructor.name, isSecureContext, origin, onconnect === self.onconnect, typeof onconnect, onerror, crossOriginIsolated].join()')));
  await ask(async () => (await tell(w, 'Object.getOwnPropertyNames(SharedWorkerGlobalScope.prototype).sort().join() + " " + Object.keys(self).sort().slice(0, 400).join()')));
  await ask(async () => (await tell(w, '[performance.timeOrigin > 0, performance.now() > 0, performance.now() < 60000].join()')));
  await ask(async () => (await tell(w, 'new Promise((d) => setTimeout(d, 5, "later"))')));
  await ask(async () => (await tell(w, 'name = "other"; name')));
  await ask(async () => (await tell(w, 'new Promise((d) => { const v = new Worker(URL.createObjectURL(new Blob(["postMessage(typeof self + name)"])), { name: "inner" }); v.onmessage = (e) => d(e.data); v.onerror = (e) => d("error " + e.message) })')));
  await ask(async () => { const c = new BroadcastChannel('sw'); const got = new Promise(d => c.onmessage = (e) => d(e.data)); await tell(w, 'new BroadcastChannel("sw").postMessage("from shared")'); const r = await got; c.close(); return r });
  await ask(async () => { const y = new SharedWorker('/shared/module.js', { name: 'classic' }); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d([e.constructor.name, e.type, e.message, e.bubbles, e.cancelable]) }) });
  await ask(async () => { const y = new SharedWorker('/shared/module.js', 'm'); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d([e.constructor.name, e.type, e.message, e.bubbles, e.cancelable]) }) });
  await ask(async () => { const y = new SharedWorker('/shared/none.js'); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d([e.constructor.name, e.type, e.message, e.bubbles, e.cancelable]) }) });
  await ask(async () => { const y = new SharedWorker('/shared/syntax.js'); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d([e.constructor.name, e.type, e.message, e.filename, e.lineno, e.bubbles, e.cancelable]) }) });
  await ask(async () => { const y = new SharedWorker('/shared/throws.js'); const l = []; y.port.onmessage = (e) => l.push(e.data); y.onerror = (e) => l.push([e.constructor.name, e.type, e.message, e.filename, e.lineno, e.bubbles, e.cancelable]); await new Promise(d => setTimeout(d, 150)); return l });
  await ask(async () => { const u = URL.createObjectURL(new Blob(['onconnect = (e) => e.ports[0].postMessage([location.protocol, name, origin])'])); const y = new SharedWorker(u, 'b'); URL.revokeObjectURL(u); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d('error') }) });
  await ask(async () => { const y = new SharedWorker('data:text/javascript,onconnect = (e) => e.ports[0].postMessage([location.protocol, name, origin])', 'd'); return await new Promise(d => { y.port.onmessage = (e) => d(e.data); y.onerror = (e) => d('error') }) });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js', 'gone'); const a = [await tell(y, 'count'), await tell(y, 'close')]; await new Promise(d => setTimeout(d, 50)); const z = new SharedWorker('/shared/echo.js', 'gone'); return [...a, await tell(z, 'count')] });
  await ask(async () => { const y = new SharedWorker('/shared/echo.js', 'start'); const l = []; y.port.addEventListener('message', (e) => l.push(e.data)); y.port.postMessage('count'); await new Promise(d => setTimeout(d, 60)); l.push('before'); y.port.start(); await new Promise(d => setTimeout(d, 30)); return l });
  await ask(async () => { const m = new MessageChannel(); const got = new Promise(d => m.port1.onmessage = (e) => d(e.data)); w.port.postMessage('0'); const r = tell(w, 'new Promise((d) => { onconnect = null; d(String(onconnect)) })'); return [await r] });
  await ask(async () => { const s = new SharedWorker('/shared/echo.js', { name: 'ext', extendedLifetime: true }); return await tell(s, 'name') });
  await ask(async () => { const s = new SharedWorker('/shared/echo.js', { name: 'first', credentials: 'omit' }); return await new Promise(d => { s.port.onmessage = (e) => d(e.data); s.onerror = (e) => d([e.constructor.name, e.type, e.message]); s.port.postMessage('name') }) });
  return out;
})()

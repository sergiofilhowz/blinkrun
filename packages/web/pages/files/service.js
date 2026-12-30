// A service worker that does what it is asked: messages carry code, `self.answer` decides on requests.
self.happened = [`script ${self.registration?.installing?.state} ${self.serviceWorker?.state}`];
self.answer = () => undefined;
for (const kind of ["install", "activate"]) addEventListener(kind, (e) => { happened.push(`${kind} ${e.constructor.name} ${self.serviceWorker.state} ${e.cancelable} ${e.bubbles}`); });
addEventListener("fetch", (e) => {
  const path = e.request.url.replace(location.origin, "");
  happened.push(`fetch ${path}`);
  const given = answer(e, path);
  if (given !== undefined) e.respondWith(given);
});
addEventListener("message", (e) => {
  if (!e.data?.code) { happened.push(`message ${JSON.stringify(e.data)} ${e.constructor.name} ${e.source?.constructor.name} ${e.origin}`); return; }
  const tell = (v) => e.ports[0].postMessage(v);
  e.waitUntil((async () => {
    try { tell(await eval(`(async () => (${e.data.code}))()`)); } catch (x) { tell(`THROWS ${x instanceof DOMException ? "DOM " : ""}${x.name}: ${x.message}`); }
  })());
});

// Answers navigations below its scope with documents of its own.
const log = [];
addEventListener("fetch", (e) => {
  const path = e.request.url.replace(location.origin, "");
  log.push([path, e.request.mode, e.request.destination, e.request.redirect, e.request.credentials, e.clientId === "" ? "" : typeof e.clientId, e.resultingClientId.length, e.isReload]);
  if (path.includes("made")) e.respondWith(new Response("<!doctype html><title>made</title><p>made here<script>onmessage = async (e) => { if (e.data === 'reload') return location.reload(); const own = navigator.serviceWorker; parent.postMessage(['says', own.controller && [own.controller.state, String(own.controller)], (await own.ready).scope, (await own.getRegistration())?.scope], '*') }; parent.postMessage([location.href, document.referrer, navigator.serviceWorker.controller?.scriptURL], '*')</script>", { headers: { "content-type": "text/html" } }));
  else if (path.includes("fails")) e.respondWith(Promise.reject(new Error("no")));
  else if (path.includes("again")) e.respondWith(fetch(e.request));
  else if (path.includes("part")) e.respondWith(fetch("/workers/part.js"));
});
addEventListener("activate", (e) => e.waitUntil(clients.claim()));
addEventListener("message", (e) => { if (e.data === "log") e.source.postMessage(log.splice(0)); else e.waitUntil((async () => { const all = await clients.matchAll({ type: "all" }); e.source.postMessage(all.map((c) => [c.constructor.name, c.type, c.frameType, c.url]).sort()); })()); });
const channel = new BroadcastChannel("pages"); channel.onmessage = (e) => channel.postMessage("heard " + e.data);

// Static routes: what each call of `addRoutes` said is told to who asks; `seen` has the requests that came as events.
const said = []; const seen = [];
addEventListener("install", (e) => {
  const t = async (rules) => { try { said.push(String(await e.addRoutes(rules))); } catch (x) { said.push(`${x.name}: ${x.message}`); } };
  e.waitUntil((async () => {
    await t(); await t({}); await t({ condition: {}, source: "network" }); await t({ condition: { requestMethod: "GET" } });
    await t({ condition: { requestMethod: "GET" }, source: "x" }); await t({ condition: { requestMode: "x" }, source: "network" });
    await t([]);
    await t({ condition: { requestMethod: "PUT" }, source: "network" });
    await t([{ condition: { not: { or: [{ requestMode: "navigate" }, { requestMethod: "POST" }, { requestDestination: "script" }] } }, source: "network" }]);
    const c = await caches.open("routed"); await c.put("/service/r/kept", new Response("kept"));
    await skipWaiting();
  })());
});
addEventListener("activate", (e) => e.waitUntil(clients.claim()));
// Its documents run what their address asks for, and tell the page around them.
addEventListener("fetch", (e) => { seen.push(e.request.method + " " + e.request.mode + " " + e.request.destination); e.respondWith(new Response("<p id=made>made " + e.request.url + "<script>(async () => { const t = async (u, i) => { const a = await fetch(u, i).catch(String); return typeof a === 'string' ? a : [a.status, (await a.text()).slice(0, 20)] }; parent.postMessage([document.body.textContent.slice(0, 50), await t('/workers/more.js'), await t('/service/r/x', { method: 'POST', body: '1' })], '*') })()</script>", { headers: { "content-type": "text/html" } })); });
addEventListener("message", (e) => e.source.postMessage({ said, seen }));

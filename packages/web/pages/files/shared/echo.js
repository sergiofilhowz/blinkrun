// A shared worker that numbers whoever comes, and says what it is asked.
let count = 0;
const all = [];
onconnect = (e) => {
  count += 1;
  const port = e.ports[0];
  all.push(port);
  const event = [e.constructor.name, e.type, String(e.data), e.origin, e.lastEventId, e.source === port, e.ports.length, Object.isFrozen(e.ports), e.target === self, e.bubbles, e.cancelable];
  port.onmessage = async (m) => {
    const ask = m.data;
    if (ask === "count") return port.postMessage(count);
    if (ask === "event") return port.postMessage(event);
    if (ask === "name") return port.postMessage(name);
    if (ask === "close") { close(); return port.postMessage("closed"); }
    if (ask.all) { for (const p of all) p.postMessage(ask.all); return; }
    try { port.postMessage(await (0, eval)(ask)); } catch (x) { port.postMessage("THROWS " + x); }
  };
};

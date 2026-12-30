// From the end of the text to `load` in one piece: no message or timer of a script comes in between.
(async () => {
  const tools = `<p id=p>words</p><script>window.lg = []; const say = t => lg.push(t); const busy = ms => { const t = performance.now(); while (performance.now() - t < ms); }; const ch = new MessageChannel(); ch.port1.onmessage = e => say(e.data); const post = t => ch.port2.postMessage(t); document.addEventListener('DOMContentLoaded', () => say('ready')); addEventListener('load', () => say('load'));</` + `script>`;
  const out = {};
  for (const [name, body] of Object.entries({
    parse: "setTimeout(say, 0, '0'); post('m')",
    parse2: "post('m'); setTimeout(say, 0, '0')",
    parseBusy: "setTimeout(say, 2, 't'); busy(4); setTimeout(say, 0, '0'); post('m')",
    ready: "document.addEventListener('DOMContentLoaded', () => { setTimeout(say, 0, '0'); post('m') })",
    readyBusy: "document.addEventListener('DOMContentLoaded', () => { setTimeout(say, 2, 't'); busy(4); setTimeout(say, 0, '0'); post('m') })",
    late: "setTimeout(() => { setTimeout(say, 2, 't'); busy(4); setTimeout(say, 0, '0'); post('m') }, 0)",
    late1: "setTimeout(() => { setTimeout(say, 0, '0'); post('m') }, 0); busy(8)",
    lateFive: "setTimeout(() => { setTimeout(say, 2, 't'); busy(4); setTimeout(say, 0, '0'); post('m') }, 5); busy(8)",
    message: "ch.port1.onmessage = (e) => { say(e.data); if (e.data === 'a') { setTimeout(say, 0, '0'); post('m') } }; post('a')",
    promise: "Promise.resolve().then(() => post('p')); requestAnimationFrame(() => {}); queueMicrotask(() => say('q'))",
    image: "const i = new Image(); i.onload = () => { say('image'); post('m'); setTimeout(say, 0, '0') }; i.src = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7'",
    frame: "<\/script><iframe srcdoc=x onload=\"say('frame'); post('m'); setTimeout(say, 0, '0')\"></iframe><script>post('n')",
    style: "<\/script><style onload=\"say('style');post('m')\">p{color:red}</style><script>post('n')",
    imageError: "<\/script><img src='data:image/gif;base64,AAAA' onerror=\"say('image'); post('m')\"><script>post('n')",
    object: "<\/script><object data='data:text/html,x' onload=\"say('object'); post('m')\"></object><script>post('n')",
  })) {
    const seen = {};
    for (let i = 0; i < 2; i++) {
      const f = document.createElement('iframe'); f.srcdoc = `<!doctype html>${tools}<script>${body}</` + `script>`;
      const loaded = new Promise((r) => f.onload = r); document.body.append(f); await loaded; await new Promise((r) => setTimeout(r, 25));
      const told = f.contentWindow.lg.join(); seen[told] = (seen[told] ?? 0) + 1; f.remove();
    }
    out[name] = Object.entries(seen).sort((a, b) => b[1] - a[1]).map(([k, n]) => k + ' x' + n);
  }
  return out;
})()

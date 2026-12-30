(async () => {
  const out = {};
  const text = `<!doctype html><title>new</title><script>window.seen = [typeof early, document.readyState, document.body === null]; var mine = 1</script><style>p { width: 40px }</style><p id=p>one</p>`;
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  const early = (w, log) => {
    w.early = 5;
    w.onload = (e) => log.push('onload ' + (e.target === w.document) + ' ' + (e.currentTarget === w));
    for (const type of ['load', 'DOMContentLoaded', 'pageshow', 'pagehide', 'unload', 'visibilitychange']) w.addEventListener(type, () => log.push(type + ' ' + w.document.title));
    w.document.addEventListener('DOMContentLoaded', () => log.push('old document'));
    w.setTimeout(() => log.push('timer'), 0);
    w.setTimeout(() => log.push('late timer'), 300);
    w.Promise.resolve().then(() => log.push('promise'));
    w.document.title = 'old';
    w.document.body.append('text');
    w.customElements.define('x-early', class extends w.HTMLElement {});
    w.navigator.mine = 2;
    w.document.mine = 3;
    return { document: w.document, body: w.document.body, location: w.location, navigator: w.navigator, history: w.history, performance: w.performance, storage: w.sessionStorage, viewport: w.visualViewport, registry: w.customElements, HTMLElement: w.HTMLElement, selection: w.getSelection(), Array: w.Array };
  };
  const late = (w, log, k) => {
    const now = { document: w.document, body: w.document.body, location: w.location, navigator: w.navigator, history: w.history, performance: w.performance, storage: w.sessionStorage, viewport: w.visualViewport, registry: w.customElements, HTMLElement: w.HTMLElement, selection: w.getSelection(), Array: w.Array };
    const p = w.document.getElementById('p');
    return {
      log, seen: w.seen, kept: Object.keys(now).filter((name) => now[name] === k[name]),
      early: [w.early, w.mine, typeof w.onload, w.document.mine, w.navigator.mine, typeof w.customElements.get('x-early')],
      old: [k.document.URL, k.document.title, k.document.defaultView, k.body.isConnected, k.body.ownerDocument === k.document, k.document.readyState, k.body.textContent, k.document.childNodes.length],
      now: [w.document.title, w.document.readyState, w.document.compatMode, w.document.defaultView === w, w.document.visibilityState, w.document.styleSheets.length, w.length],
      shown: p && [p.getBoundingClientRect().width, w.getComputedStyle(p).display, w.document.elementFromPoint(12, 20)?.id, w.p === p, p.ownerDocument === w.document],
    };
  };
  const cases = {
    srcdoc: (f) => { f.srcdoc = text; document.body.append(f); },
    blob: (f) => { f.src = URL.createObjectURL(new Blob([text], { type: 'text/html' })); document.body.append(f); },
    later: (f) => { document.body.append(f); f.srcdoc = text; },
    sandbox: (f) => { f.sandbox = 'allow-same-origin allow-scripts'; f.srcdoc = text; document.body.append(f); },
  };
  for (const [name, make] of Object.entries(cases)) {
    const f = document.createElement('iframe');
    const log = [];
    const loaded = new Promise((done) => { f.onload = () => { log.push('owner'); done(); }; });
    make(f);
    const w = f.contentWindow;
    const kept = early(w, log);
    await loaded;
    await wait(400);
    if (name === 'later') kept.document = kept.body = document.implementation.createHTMLDocument('');
    for (const [key, value] of Object.entries(late(w, log, kept))) out[`${name} ${key}`] = value;
    out[`${name} window`] = f.contentWindow === w;
    f.remove();
  }
  const f = document.createElement('iframe');
  f.name = 'kid';
  document.body.append(f);
  const w = f.contentWindow;
  out.opener = [w.opener === null, open('', 'kid') === w, w.opener === window, open('', '_self') === window];
  w.opener = null;
  open('', 'kid');
  out.cleared = w.opener === null;
  return out;
})()

(async () => {
  // What `document.open()` makes of the document of a frame when another page calls it.
  const out = {};
  const home = location.href, short = (u) => String(u).replace(home, 'HOME').replace(location.origin, '');
  const frame = async (src) => { const f = document.createElement('iframe'); if (src) f.src = src; const loaded = new Promise((d) => { f.onload = d; }); document.body.append(f); await loaded; f.onload = null; return f; };
  const say = (f) => { const d = f.contentDocument, w = f.contentWindow; return [short(d.URL), short(w.location.href), short(d.baseURI), d.characterSet, d.compatMode, d.readyState, d.referrer && short(d.referrer), d.childNodes.length, w.history.length === history.length].join(' '); };
  const sources = { blank: '', srcdoc: 'about:srcdoc', blob: URL.createObjectURL(new Blob(['<!doctype html><meta charset=shift_jis><base href="/x/"><p>1'], { type: 'text/html' })) };
  for (const [name, src] of Object.entries(sources)) {
    const f = document.createElement('iframe'); if (name === 'srcdoc') f.srcdoc = '<meta charset=shift_jis><p>1'; else if (src) f.src = src;
    const loaded = new Promise((d) => { f.onload = d; }); document.body.append(f); await loaded;
    let loads = 0; f.onload = () => loads++;
    const line = [say(f).replace(/blob:\S+/g, 'BLOB')];
    f.contentDocument.open(); line.push('open ' + say(f));
    f.contentDocument.write('<p>2'); line.push('write ' + say(f));
    f.contentDocument.close(); line.push('close ' + say(f));
    await new Promise((d) => setTimeout(d, 30));
    line.push('later ' + say(f) + ' loads ' + loads);
    out[name] = line.join(' | ');
    f.remove();
  }
  {
    // The frame's own script keeps its address, also when we call it.
    const f = await frame(); f.contentWindow.eval('function open_here() { document.open(); document.write("x"); document.close(); }');
    f.contentWindow.open_here(); out.own = say(f); f.contentDocument.open(); out.own_then = say(f); f.contentDocument.close();
    f.contentWindow.setTimeout('document.open(); document.close()'); await new Promise((d) => setTimeout(d, 20)); out.own_timer = say(f); f.remove();
    const g = await frame(); g.contentDocument.write('w'); out.write_only = say(g); g.contentDocument.close(); g.remove();
    const h = await frame(); location.hash = 'here'; h.contentDocument.open(); out.hash = say(h); h.contentDocument.close(); h.remove(); history.replaceState(null, '', home);
  }
  // Listeners go, those behind shadow roots too.
  {
    const f = await frame(), d = f.contentDocument, ran = [];
    const shadow = d.body.attachShadow({ mode: 'open' }), child = shadow.appendChild(d.createElement('b')), loose = d.createElement('i');
    const all = { window: f.contentWindow, document: d, body: d.body, shadow, child, loose };
    for (const [k, t] of Object.entries(all)) t.addEventListener('x', () => ran.push(k));
    d.open(); for (const t of Object.values(all)) t.dispatchEvent(new Event('x'));
    out.listeners = ran.join(); d.close(); f.remove();
  }
  // Nobody writes while the parser makes an element of a class.
  {
    const f = await frame(), w = f.contentWindow, d = f.contentDocument, said = [];
    const attempt = (what, call) => { try { call(); said.push(what + ' ok'); } catch (e) { said.push(`${what} ${e.name}: ${e.message}`); } };
    const all = (where) => { attempt(where + ' open', () => d.open()); attempt(where + ' write', () => d.write('<i></i>')); attempt(where + ' writeln', () => d.writeln('<i></i>')); attempt(where + ' close', () => d.close()); };
    d.open();
    w.customElements.define('x-a', class extends w.HTMLElement { static observedAttributes = ['title']; constructor() { super(); all('made'); } attributeChangedCallback() { all('attribute'); } });
    d.write('<x-a title=1></x-a>'); d.close();
    out.locked = said.join(' | ') + ' ' + d.querySelectorAll('i').length;
    said.length = 0; d.createElement('x-a'); out.made = said.join(' | ');
    f.remove();
  }
  // Three arguments are `window.open`.
  {
    const said = []; for (const d of [document.implementation.createHTMLDocument(''), document.implementation.createDocument(null, 'x')]) for (const args of [[], ['/x', '', ''], ['text/html', 'replace']]) try { said.push(d.open(...args) === d); } catch (e) { said.push(`${e.name}: ${e.message}`); }
    out.windowless = said.join(' | ');
  }
  // A frame that a listener opens while it hears of `load` has no other; one that goes is told so once.
  {
    const f = document.createElement('iframe'); let loads = 0; f.src = 'about:blank';
    f.onload = () => { if (++loads > 3) return; const d = f.contentDocument; d.open(); d.write('<script defer src="data:text/javascript,parent.deferred = 1"></' + 'script>'); d.close(); };
    document.body.append(f); await new Promise((d) => setTimeout(d, 60)); out.once = loads + ' ' + window.deferred;
    const g = document.createElement('iframe'); f.contentDocument.body.append(g); const heard = [];
    for (const k of ['pagehide', 'visibilitychange', 'unload']) g.contentWindow.addEventListener(k, () => { heard.push(k + ' ' + f.contentDocument.childNodes.length); f.contentDocument.open(); heard.push(f.contentDocument.childNodes.length); });
    g.remove(); out.told = heard.join(); f.remove();
  }
  // Rejections that a call from another window leaves behind.
  {
    const f = await frame(), said = []; let p;
    for (const [n, w] of [['here', window], ['there', f.contentWindow]]) w.addEventListener('unhandledrejection', (e) => { said.push(`${n} ${e.reason} ${e.promise === p}`); e.preventDefault(); });
    p = f.contentWindow.Promise.reject(1); await new Promise((d) => setTimeout(d, 30)); p = f.contentWindow.eval('Promise.reject(2)'); await new Promise((d) => setTimeout(d, 30)); out.rejected = said.join(); f.remove();
  }
  return out;
})()

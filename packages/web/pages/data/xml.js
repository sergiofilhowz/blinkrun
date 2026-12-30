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
  // Documents of XML: their scripts run as they are read, and their bytes say how they are encoded.
  const X = 'xmlns="http://www.w3.org/1999/xhtml"';
  const doc = (text, type = 'application/xhtml+xml') => new Promise((yes) => {
    const f = document.createElement('iframe');
    window.said = [];
    f.onload = () => { const d = f.contentDocument; yes([d, said.join(' | ')]); setTimeout(() => f.remove()); };
    f.src = URL.createObjectURL(new Blob([].concat(text), { type }));
    document.body.append(f);
  });
  const say = (what) => `parent.said.push(${what})`;
  const far = (what) => `src="data:text/javascript,${encodeURIComponent(say(what))}"`;
  const seen = `document.readyState + ' ' + document.getElementsByTagName('*').length`;
  await ask(async () => (await doc(`<html ${X}><head><script ${far("'a'")}></script><script>${say("'b'")}</script></head><body><script ${far("'c'")}/><p/><script>${say("'d'")}</script></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><head><script>${say(seen)}</script><title>t</title></head><body><p/><script>${say(seen)}</script><p/><p/></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><head><script defer="" ${far("'defer'")}></script><script async="" ${far("'x'.slice(1)")}></script><script type="module">${say("'module'")}</script></head><body><script>${say("'inline'")}</script></body></html>`))[1]);
  await ask(async () => { const [d, s] = await doc(`<html ${X}><head><script>${say("'first'")}</script></head><body><p>1</p><b></i><script>${say("'never'")}</script></body></html>`); return [s, d.querySelectorAll('parsererror').length, d.querySelectorAll('p').length]; });
  await ask(async () => (await doc(`<svg xmlns="http://www.w3.org/2000/svg"><script>${say("document.currentScript.parentNode.childNodes.length")}</script><rect/><script>${say("document.querySelectorAll('rect').length")}</script><rect/></svg>`, 'image/svg+xml'))[1]);
  await ask(async () => (await doc(`<html ${X}><body><script>document.body.append('added'); ${say("document.body.lastChild.data")}</script><p/><script>${say("document.body.childNodes.length")}</script></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><body><script>try { document.write('x'); } catch (e) { ${say("e.name + ': ' + e.message")} }</script></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><body><script>Promise.resolve().then(() => { ${say("'micro'")} }); ${say("'now'")}</script><script>${say("'next'")}</script></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><body><script><![CDATA[ if (1 < 2) ${say("'cdata'")} ]]></script></body></html>`))[1]);
  await ask(async () => (await doc(`<html ${X}><head><script>window.stop(); ${say("'stopped'")}</script></head><body><script>${say("'never'")}</script></body></html>`))[1]);
  const later = async (text) => { const f = document.createElement('iframe'); window.said = []; f.onload = () => said.push('load'); f.src = URL.createObjectURL(new Blob([text], { type: 'application/xhtml+xml' })); document.body.append(f); await new Promise((y) => setTimeout(y, 400)); return said.join(' | '); };
  await ask(async () => later(`<html ${X}><head><script type="module">${say("'module'")}</script></head><body><script>${say("'inline'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script type="module" src="data:text/javascript,${encodeURIComponent(say("'module'"))}"></script></head><body><script>${say("'inline'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script defer="" ${far("'defer'")}></script></head><body><script>${say("'inline'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script>document.addEventListener('DOMContentLoaded', () => parent.said.push('dcl'))</script><script async="" ${far("'async'")}></script></head><body><script>${say("'inline'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script>document.addEventListener('DOMContentLoaded', () => parent.said.push('dcl'))</script><script type="module">${say("'module'")}</script><script defer="" ${far("'defer'")}></script></head><body><script>${say("'inline'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script>setTimeout(() => parent.said.push(document.readyState), 200); window.stop(); ${say("'stopped'")}</script></head><body><script>${say("'never'")}</script></body></html>`));
  await ask(async () => later(`<html ${X}><head><script>window.said = 1; const l = document.createElement('style'); l.textContent = '@import url("data:text/css,b{}")'; document.head.append(l);</script><script>${say("'after'")}</script></head><body><script>${say("'never'")}</script></body></html>`));
  // How the bytes are read.
  const bytes = (...list) => new Uint8Array(list);
  const wide = (text, big, mark) => { const out = mark ? (big ? [0xFE, 0xFF] : [0xFF, 0xFE]) : []; for (const c of text) { const n = c.charCodeAt(0); out.push(...(big ? [n >> 8, n & 255] : [n & 255, n >> 8])); } return new Uint8Array(out); };
  const root = ([d]) => [d.characterSet, d.documentElement.textContent, d.xmlEncoding];
  await ask(async () => root(await doc([bytes(0xEF, 0xBB, 0xBF), '<r>é</r>'], 'text/xml')));
  await ask(async () => root(await doc(wide('<r>é</r>', false, true), 'text/xml')));
  await ask(async () => root(await doc(wide('<r>é</r>', true, true), 'text/xml')));
  await ask(async () => root(await doc(wide('<?xml version="1.0"?><r>é</r>', false, false), 'text/xml')));
  await ask(async () => root(await doc(wide('<?xml version="1.0"?><r>é</r>', true, false), 'text/xml')));
  await ask(async () => root(await doc(['<?xml version="1.0" encoding="windows-1252"?><r>', bytes(0xE9), '</r>'], 'text/xml')));
  await ask(async () => root(await doc(['<?xml version="1.0" encoding="utf-16"?><r>é</r>'], 'text/xml')));
  await ask(async () => root(await doc(['<r>é</r>'], 'text/xml; charset=windows-1252')));
  await ask(async () => root(await doc(['<?xml version="1.0" encoding="windows-1252"?><r>é</r>'], 'text/xml; charset=utf-8')));
  await ask(async () => (await doc([bytes(0xFF, 0xFE, 0, 0), wide('<r/>', false, false)], 'text/xml'))[0].characterSet);
  // What browsers read no more.
  await ask(async () => { const [d] = await doc(['<meta charset=iso-2022-kr><p>abc'], 'text/html'); return [d.characterSet, d.body.textContent, d.querySelectorAll('p').length]; });
  await ask(async () => { const [d] = await doc(['<p>abc'], 'text/html; charset=hz-gb-2312'); return [d.characterSet, d.body.textContent, d.querySelectorAll('p').length]; });
  await ask(async () => { const r = new FileReader(); r.readAsText(new Blob(['abc']), 'iso-2022-cn'); await new Promise((y) => r.onload = y); return r.result; });
  await ask(async () => new TextDecoder('iso-2022-kr'));
  await ask(async () => new TextDecoder('replacement'));
  await ask(async () => { const f = document.createElement('form'); f.acceptCharset = 'iso-2022-kr'; f.innerHTML = '<input name=_charset_ type=hidden><input name=a value=é>'; const i = document.createElement('iframe'); i.name = 'to'; document.body.append(i, f); f.target = 'to'; f.action = 'about:blank'; f.submit(); await new Promise((y) => setTimeout(y, 200)); const at = i.contentWindow.location.href; i.remove(); f.remove(); return at; });
  // Names that differ only in surrogates that stand alone.
  await ask(async () => [...new URLSearchParams({ '\uD835x': '1', xx: '2', '\uD83Dx': '3' })]);
  await ask(async () => [...await new Response('\uFEFFtest=\uFEFF', { headers: { 'content-type': 'application/x-www-form-urlencoded' } }).formData()].map((p) => p.map((t) => [...t].map((c) => c.charCodeAt(0).toString(16)).join())));
  return out;
})()

(async () => {
  // Documents in no window: their addresses, what those in them are relative to, and their sheets.
  const out = {}, tell = (n, f) => { try { out[n] = f(); } catch (e) { out[n] = e.name + ': ' + e.message; } };
  const told = d => [d.URL, d.baseURI, d.contentType, d.compatMode, d.characterSet, d.readyState, String(d.location), d.defaultView, d.referrer, d.styleSheets.length].join('|');
  tell('length', () => Document.parseHTMLUnsafe.length + Document.parseHTMLUnsafe.name + JSON.stringify(Object.getOwnPropertyDescriptor(Document, 'parseHTMLUnsafe')));
  tell('none', () => Document.parseHTMLUnsafe());
  tell('unsafe', () => told(Document.parseHTMLUnsafe('<p>a')));
  tell('parser', () => told(new DOMParser().parseFromString('<p>a', 'text/html')));
  tell('parser xml', () => told(new DOMParser().parseFromString('<p>a</p>', 'text/xml')));
  tell('impl', () => told(document.implementation.createHTMLDocument('t')));
  tell('new', () => told(new Document()));
  tell('shadow', () => Document.parseHTMLUnsafe('<div id=h><template shadowrootmode=open><b>1</b></template></div>').getElementById('h').shadowRoot.innerHTML);
  tell('shadow parser', () => String(new DOMParser().parseFromString('<div id=h><template shadowrootmode=open><b>1</b></template></div>', 'text/html').getElementById('h').shadowRoot));
  tell('base', () => { const d = Document.parseHTMLUnsafe('<base href="/x/"><a href=y>q</a>'); return [d.URL, d.baseURI, d.links[0].href].join('|'); });
  tell('sheets', () => { const d = Document.parseHTMLUnsafe('<style>a{color:red}</style>'); return [d.styleSheets.length, d.querySelector('style').sheet, d.styleSheets[0]?.cssRules.length].join('|'); });
  tell('sheets parser', () => { const d = new DOMParser().parseFromString('<style>a{color:red}</style>', 'text/html'); return [d.styleSheets.length, d.querySelector('style').sheet, d.styleSheets[0]?.cssRules.length].join('|'); });
  tell('sheets impl', () => { const d = document.implementation.createHTMLDocument(''); d.head.innerHTML = '<style>a{color:red}</style>'; return [d.styleSheets.length, d.querySelector('style').sheet].join('|'); });
  tell('sheets impl append', () => { const d = document.implementation.createHTMLDocument(''); const s = d.createElement('style'); s.textContent = 'a{color:red}'; d.head.append(s); return [d.styleSheets.length, s.sheet && s.sheet.cssRules.length].join('|'); });
  tell('sheets xhtml', () => { const d = new DOMParser().parseFromString('<html xmlns="http://www.w3.org/1999/xhtml"><head><style>a{color:red}</style></head></html>', 'application/xhtml+xml'); return [d.styleSheets.length, d.querySelector('style').sheet].join('|'); });
  tell('options', () => Document.parseHTMLUnsafe('<script>1</' + 'script><b onclick=a>', { sanitizer: {} }).documentElement.outerHTML);
  tell('options runScripts', () => Document.parseHTMLUnsafe('<b>', { runScripts: true }).documentElement.outerHTML);
  const say = d => { const a = d.links[0], i = d.images[0], f = d.forms[0]; return [d.URL, d.baseURI, a.href, a.host, String(a), i.src, f.action, a.baseURI, d.querySelector('base')?.href, d.querySelector('link')?.href].join(' | '); };
  const html = b => b + '<link href=l><a href="y?q#h">q</a><img src=z><form action=f></form>';
  for (const [n, b] of [['none', ''], ['rel', '<base href="/x/">'], ['abs', '<base href="http://o.test/d/e">'], ['bad', '<base href="http://[">'], ['data', '<base href="data:text/html,1">'], ['js', '<base href="javascript:1">'], ['two', '<base target=q><base href=/a/><base href=/b/>'], ['empty', '<base href="">']]) {
    tell(n + ' parser', () => say(new DOMParser().parseFromString(html(b), 'text/html')));
    tell(n + ' impl', () => { const d = document.implementation.createHTMLDocument(''); d.body.innerHTML = html(b); return say(d); });
    tell(n + ' unsafe', () => say(Document.parseHTMLUnsafe(html(b))));
  }
  tell('removed', () => { const d = new DOMParser().parseFromString(html('<base href="/x/">'), 'text/html'); const r = [d.baseURI]; const b = d.querySelector('base'); b.href = '/w/'; r.push(d.baseURI, d.links[0].href); b.remove(); r.push(d.baseURI, d.links[0].href, b.baseURI, b.href); return r.join(' | '); });
  tell('detached', () => { const d = new DOMParser().parseFromString(html('<base href="/x/">'), 'text/html'); const a = d.createElement('a'); a.href = 'k'; return a.href + ' ' + a.baseURI; });
  tell('template', () => { const t = document.createElement('template'); t.innerHTML = '<base href=/t/><a href=k></a>'; const a = t.content.querySelector('a'); return a.href + ' ' + a.baseURI + ' ' + t.content.ownerDocument.URL + ' ' + t.content.ownerDocument.baseURI; });
  tell('sheet follows', () => { const d = new DOMParser().parseFromString('<style>a{color:red}</style>', 'text/html'), s = d.querySelector('style'), was = s.sheet; s.textContent = 'b{} c{}'; const r = [was === d.styleSheets[0], was.ownerNode === s, d.styleSheets[0].cssRules.length, was.ownerNode]; s.remove(); r.push(s.sheet); d.head.append(s); const n = document.adoptNode(s); r.push(n.sheet); document.head.append(n); r.push(n.sheet.cssRules.length, document.styleSheets.length); n.remove(); return r.map(String).join('|'); });
  return out;
})()

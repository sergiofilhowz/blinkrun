(async () => {
  // Attributes of handlers made in each kind of document without a window, looked at only after they came here.
  const out = {};
  globalThis.ran = [];
  const host = document.body.appendChild(document.createElement('div'));
  const text = '<b onclick="ran.push(1)"></b>';
  const docs = {
    template: () => document.createElement('template').content.ownerDocument,
    parser: () => new DOMParser().parseFromString('', 'text/html'),
    xml: () => new DOMParser().parseFromString('<a/>', 'text/xml'),
    created: () => document.implementation.createHTMLDocument(''),
    createdXml: () => document.implementation.createDocument('http://www.w3.org/1999/xhtml', 'html', null),
    empty: () => new Document(),
    unsafe: () => Document.parseHTMLUnsafe(''),
    request: () => new Promise((done) => { const x = new XMLHttpRequest(); x.open('GET', 'data:text/html,<p>'); x.responseType = 'document'; x.onloadend = () => done(x.response); x.send(); }),
    clone: () => document.cloneNode(false),
  };
  const makes = {
    set: (d) => { const b = d.createElementNS('http://www.w3.org/1999/xhtml', 'b'); b.setAttribute('onclick', 'ran.push(1)'); return b; },
    markup: (d) => { const p = d.createElementNS('http://www.w3.org/1999/xhtml', 'p'); p.innerHTML = '<b onclick="ran.push(1)"></b>'; return p.firstChild; },
    copied: (d) => { const p = document.createElement('p'); p.innerHTML = text; return d.importNode(p.firstChild, true); },
    adopted: (d) => { const p = document.createElement('p'); p.innerHTML = text; return d.adoptNode(p.firstChild); },
    looked: (d) => { const b = d.createElementNS('http://www.w3.org/1999/xhtml', 'b'); b.setAttribute('onclick', 'ran.push(1)'); b.onclick; return b; },
    clicked: (d) => { const b = d.createElementNS('http://www.w3.org/1999/xhtml', 'b'); b.setAttribute('onclick', 'ran.push(1)'); b.click(); return b; },
    again: (d) => { const b = d.createElementNS('http://www.w3.org/1999/xhtml', 'b'); b.setAttribute('onclick', 'ran.push(1)'); b.click(); b.setAttribute('onclick', 'ran.push(1)'); return b; },
    went: (d) => { const p = document.createElement('p'); p.innerHTML = text; const b = p.firstChild; b.onclick; d.adoptNode(b); ran.push('far'); b.click(); return b; },
    sent: (d) => { const p = document.createElement('p'); p.innerHTML = text; const b = p.firstChild; d.adoptNode(b); ran.push(typeof b.onclick); b.click(); return b; },
  };
  for (const [name, maker] of Object.entries(docs)) {
    const line = [];
    for (const [how, make] of Object.entries(makes)) {
      ran.length = 0;
      try { const d = await maker(); const b = make(d); host.append(b); ran.push('here'); b.click(); line.push(`${how} ${typeof b.onclick} ${ran}`); } catch (e) { line.push(`${how} ${e.name}`); }
    }
    out[name] = line.join(' | ');
  }
  host.remove();
  return out;
})()

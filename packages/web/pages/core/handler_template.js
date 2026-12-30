(async () => {
  // Handlers in attributes of what is in a template: they are made there, and go wherever the element goes.
  const out = {};
  globalThis.ran = [];
  const host = document.body.appendChild(document.createElement('div'));
  const text = `<div><b onclick="ran.push('b ' + (this.ownerDocument === document) + ' ' + (event.currentTarget === this))"></b><img src="data:," onerror="ran.push('img')"><input type=checkbox oninput="ran.push('input ' + this.checked)"></div>`;
  const wait = () => new Promise((done) => setTimeout(done, 20));
  const make = { parsed: () => { host.innerHTML = `<template>${text}</template>`; return host.firstChild; }, set: () => { const t = document.createElement('template'); t.innerHTML = text; return t; }, nested: () => { const t = document.createElement('template'); t.innerHTML = `<template>${text}</template>`; return t.content.firstChild; } };
  const ways = { still: (n) => n, clone: (n) => n.cloneNode(true), deep: (n, t) => t.cloneNode(true).content.firstChild, import: (n) => document.importNode(n, true), move: (n) => n, adopt: (n) => document.adoptNode(n), text: (n) => { const d = document.createElement('div'); d.innerHTML = n.outerHTML; return d.firstChild; } };
  for (const [kind, maker] of Object.entries(make)) for (const [way, bring] of Object.entries(ways)) {
    ran.length = 0;
    const template = maker();
    const node = bring(template.content.firstChild, template);
    const line = [typeof node.firstChild.onclick];
    node.firstChild.click();
    line.push('before: ' + ran.join('; ')); ran.length = 0;
    if (way !== 'still') host.append(node);
    line.push(typeof node.firstChild.onclick);
    node.firstChild.click(); node.lastChild.click();
    await wait();
    line.push('after: ' + ran.join('; '));
    out[`${kind} ${way}`] = line.join(' | ');
    host.replaceChildren();
  }
  // The same behind shadow roots that a text declares.
  const inner = `<div><template shadowrootmode=open shadowrootclonable>${text}</template></div>`;
  const shadows = {
    unsafe: () => { host.setHTMLUnsafe(inner); return host.firstChild; },
    far: () => host.appendChild(Document.parseHTMLUnsafe(inner).body.firstChild),
    copy: () => { const d = document.createElement('div'); d.setHTMLUnsafe(inner); return host.appendChild(d.firstChild.cloneNode(true)); },
    written: () => { const d = document.implementation.createHTMLDocument(''); d.write(inner); d.close(); return host.appendChild(d.body.firstChild); },
  };
  for (const [kind, maker] of Object.entries(shadows)) {
    ran.length = 0;
    const root = maker().shadowRoot;
    if (!root) { out[`shadow ${kind}`] = 'none'; host.replaceChildren(); continue; }
    root.firstChild.firstChild.click(); root.firstChild.lastChild.click();
    await wait();
    out[`shadow ${kind}`] = ran.join('; ');
    host.replaceChildren();
  }
  // Written in pieces: what is there keeps its handlers.
  const slow = document.implementation.createHTMLDocument(''); slow.open();
  slow.write('<b onclick="ran.push(1)"></b><details open></details>'); const first = slow.querySelector('b'); first.click(); slow.querySelector('details').ontoggle = () => ran.push('toggle');
  slow.write('<b onclick="ran.push(2)"></b>'); await wait();
  ran.push('here'); host.append(first, slow.querySelector('b')); for (const b of host.children) b.click();
  out.pieces = ran.join('; ');
  const t = document.createElement('template'); t.innerHTML = '<i></i>';
  const i = t.content.firstChild; ran.length = 0;
  i.setAttribute('onclick', 'ran.push("later")'); ran.length = 0; i.click();
  out.later = `${typeof i.onclick} ${ran}`; ran.length = 0;
  host.append(i); i.click(); out.later_in = `${typeof i.onclick} ${ran}`;
  ran.length = 0;
  t.innerHTML = '<u></u>'; const u = t.content.firstChild; u.onclick = () => ran.push('property'); u.click(); host.append(u.cloneNode()); host.lastChild.click(); host.append(u); u.click();
  out.property = `${ran}`;
  const body = new DOMParser().parseFromString('<template><b onclick="ran.push(1)"></b></template>', 'text/html');
  const far = body.head.firstChild.content.firstChild; ran.length = 0; host.append(far); far.click(); out.far_template = `${typeof far.onclick} ${ran}`;
  ran.length = 0;
  t.innerHTML = '<body onload="ran.push(2)"><p>'; out.body = t.innerHTML;
  const b = document.createElement('body'); t.content.append(b); b.setAttribute('onhashchange', 'ran.push(3)'); out.window = `${typeof window.onhashchange} ${typeof b.onhashchange}`;
  host.remove();
  return out;
})()

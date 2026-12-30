(async () => {
  // Scripts of documents without a window don't run when they are brought into the page, in whatever way.
  const out = {};
  const host = document.body.appendChild(document.createElement('div'));
  const wait = () => new Promise((done) => setTimeout(done, 15));
  const makers = {
    parser: (t) => new DOMParser().parseFromString(t, 'text/html'),
    xhtml: (t) => new DOMParser().parseFromString(`<html xmlns="http://www.w3.org/1999/xhtml"><head/><body>${t}</body></html>`, 'application/xhtml+xml'),
    unsafe: (t) => Document.parseHTMLUnsafe(t),
    written: (t) => { const d = document.implementation.createHTMLDocument(); d.open(); d.write(t); d.close(); return d; },
    written_on: (t) => { const d = document.implementation.createHTMLDocument(); d.write(t); return d; },
    inner: (t) => { const d = document.implementation.createHTMLDocument(); d.body.innerHTML = t; return d; },
    inner_unsafe: (t) => { const d = document.implementation.createHTMLDocument(); d.body.setHTMLUnsafe(t); return d; },
    fragment: (t) => { const d = document.implementation.createHTMLDocument(); const r = d.createRange(); r.selectNodeContents(d.body); d.body.append(r.createContextualFragment(t)); return d; },
    of_page: (t) => { const e = document.createElement('div'); const r = document.createRange(); r.selectNodeContents(document.body); e.append(r.createContextualFragment(t)); return { body: e }; },
    inner_page: (t) => { const e = document.createElement('div'); e.innerHTML = t; return { body: e }; },
    made: () => { const d = document.implementation.createHTMLDocument(); const s = d.createElement('script'); s.textContent = 'ran++'; d.body.append(s); return d; },
    made_svg: () => { const d = document.implementation.createHTMLDocument(); const s = d.createElementNS('http://www.w3.org/2000/svg', 'script'); s.textContent = 'ran++'; d.body.append(s); return d; },
    template: (t) => { const e = document.createElement('template'); e.innerHTML = `<div>${t}</div>`; return { body: e.content.firstChild }; },
    xhr: (t) => new Promise((done) => { const x = new XMLHttpRequest(); x.responseType = 'document'; x.onload = () => done(x.responseXML); x.open('GET', 'data:text/html,' + encodeURIComponent(t)); x.send(); }),
  };
  const texts = {
    html: '<p>x</p><script>ran++</script>', svg: '<svg xmlns="http://www.w3.org/2000/svg"><script>ran++</script></svg>', src: '<script src="data:text/javascript,ran++"></script>',
    svg_href: '<svg xmlns="http://www.w3.org/2000/svg"><script href="data:text/javascript,ran++"></script></svg>', module: '<script type="module">ran++</script>', empty: '<script></script>',
  };
  const ways = { import: (n) => document.importNode(n, true), clone: (n) => n.cloneNode(true), adopt: (n) => document.adoptNode(n), append: (n) => n };
  for (const [maker, make] of Object.entries(makers)) for (const [name, text] of Object.entries(texts)) {
    if (/^made/.test(maker) && name !== 'html') continue;
    const line = [];
    for (const [way, bring] of Object.entries(ways)) {
      globalThis.ran = 0;
      const made = await make(text);
      for (const node of [...(made.head ? made.head.childNodes : []), ...made.body.childNodes]) host.append(bring(node));
      if (name === 'empty') host.querySelector('script').textContent = 'ran++';
      await wait();
      line.push(way + globalThis.ran);
      host.replaceChildren();
    }
    out[`${maker} ${name}`] = line.join(' ');
  }
  host.remove();
  return out;
})()

(async () => {
  // The address of a frame whose text is an attribute.
  const out = {};
  const wait = () => new Promise((done) => setTimeout(done, 40));
  const look = (f) => {
    const w = f.contentWindow, d = f.contentDocument;
    if (!d) return 'closed';
    return [d.URL, d.documentURI, d.baseURI === document.baseURI ? 'page base' : d.baseURI, w.location.href, w.location.protocol, w.location.pathname, String(w.origin === origin), w.history.length === history.length, d.referrer === '' ? 'none' : d.referrer === document.URL ? 'page' : d.referrer, d.body.innerHTML, d.compatMode].join(' ');
  };
  const f = document.createElement('iframe');
  f.srcdoc = '<!doctype html><p>one';
  f.onload = () => (out.loads = (out.loads || 0) + 1);
  document.body.append(f);
  out.at_once = look(f);
  await wait();
  out.first = look(f);
  f.src = 'about:blank#other';
  await wait();
  out.src_changes_nothing = look(f);
  f.srcdoc = '<p>two';
  await wait();
  out.second = look(f);
  f.srcdoc = '';
  await wait();
  out.empty = look(f);
  f.contentWindow.location.hash = 'part';
  await wait();
  out.hash = look(f);
  f.removeAttribute('srcdoc');
  await wait();
  out.gone = look(f);
  f.remove();
  const g = document.createElement('iframe');
  document.body.append(g);
  try { g.contentWindow.location.href = 'about:srcdoc'; } catch (e) { out.asked = `${e.name}: ${e.message}`; }
  await wait();
  out.by_script = look(g);
  g.remove();
  const h = document.createElement('iframe');
  h.src = 'about:srcdoc';
  document.body.append(h);
  await wait();
  out.by_src = look(h);
  h.remove();
  const deep = document.createElement('iframe');
  deep.srcdoc = `<base href="https://base.test/dir/"><iframe srcdoc="<a href=x>in</a>"></iframe>`;
  document.body.append(deep);
  await wait(); await wait();
  const inner = deep.contentDocument.querySelector('iframe');
  out.deep = `${deep.contentDocument.baseURI} ${inner.contentDocument.URL} ${inner.contentDocument.baseURI} ${inner.contentDocument.querySelector('a').href}`;
  deep.remove();
  return out;
})()

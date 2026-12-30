(async () => {
  // <frame> has a window of its own wherever it stands, also without a frameset.
  const out = {}, f = document.createElement('frame'), n = length; out.loose = `${f.contentWindow} ${f.contentDocument}`;
  f.name = 'fred'; let loads = 0; f.onload = () => loads++; document.body.append(f);
  out.there = `${length - n} ${loads} ${f.contentDocument.URL} ${f.contentDocument.body.childNodes.length} ${window.fred === f.contentWindow} ${f.contentWindow.frameElement === f} ${f.contentWindow.name}`;
  await new Promise((r) => { f.onload = r; f.src = 'data:text/html,<p>1'; }); out.far = String(f.contentDocument);
  await new Promise((r) => { f.onload = r; f.src = URL.createObjectURL(new Blob(['<title>t</title>x'], { type: 'text/html' })); }); out.near = `${f.contentDocument.title} ${f.contentWindow.length}`;
  f.remove(); out.gone = `${length - n} ${f.contentWindow} ${window.fred}`;
  const i = document.createElement('iframe'); i.srcdoc = '<!doctype html><frameset cols="50%,50%"><frame name=a src="about:blank"><frame name=b srcdoc="x"></frameset>'; await new Promise((r) => { i.onload = r; document.body.append(i); });
  const w = i.contentWindow; out.set = `${w.length} ${w.document.body.localName} ${w.a.location.href} ${w.b.location.href} ${w.b.parent === w} ${w.document.querySelectorAll('frame').length} ${w.document.documentElement.outerHTML}`; i.remove();
  return out;
})()

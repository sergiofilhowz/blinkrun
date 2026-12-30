(async () => {
  // What a document hears on its way out, whose event it is, and what it says of being seen meanwhile.
  const out = {};
  const name = (x, w) => x === w ? 'window' : x === w.document ? 'document' : x === null ? 'null' : String(x);
  const seen = (d) => !d.hasFocus ? 'gone' : [d.visibilityState, d.hidden, d.webkitVisibilityState, d.webkitHidden, d.hasFocus()].join();
  const kinds = ['load', 'DOMContentLoaded', 'pageshow', 'beforeunload', 'pagehide', 'visibilitychange', 'unload'];
  const heard = [];
  window.listen = (w) => {
    for (const k of kinds) for (const [n, o] of [['w', w], ['d', w.document]]) for (const c of [true, false])
      o.addEventListener(k, (e) => heard.push(`${n}${c ? '>' : '<'} ${k} ${name(e.target, w)} ${name(e.currentTarget, w)} ${name(e.srcElement, w)} ${e.eventPhase} ${e.composedPath().map((x) => name(x, w))} ${e.bubbles} ${e.cancelable} ${seen(w.document)}`), c);
    w.onload = function (e) { heard.push(`onload ${name(this, w)} ${name(e.target, w)}`); };
  };
  const url = (text) => URL.createObjectURL(new Blob([text], { type: 'text/html' }));
  const f = document.createElement('iframe'); f.src = url('<!doctype html><script>parent.listen(window)</script><p>1');
  await new Promise((d) => { f.onload = d; document.body.append(f); });
  await new Promise((d) => setTimeout(d, 10));
  out.arrives = heard.splice(0);
  const d1 = f.contentDocument;
  await new Promise((d) => { f.onload = d; f.src = url('<!doctype html><script>parent.listen(window)</script><p>2'); });
  await new Promise((d) => setTimeout(d, 10));
  out.navigates = heard.splice(0); out.left = seen(d1);
  const d2 = f.contentDocument; f.remove(); out.removed = heard.splice(0); out.after = seen(d2);
  // Documents that no window shows.
  out.loose = ['createHTMLDocument', 'DOMParser', 'Document', 'template'].map((k) => seen(k === 'createHTMLDocument' ? document.implementation.createHTMLDocument('') : k === 'DOMParser' ? new DOMParser().parseFromString('', 'text/html') : k === 'Document' ? new Document() : document.createElement('template').content.ownerDocument));
  // One of a script keeps the window.
  const w = []; const hear = (e) => w.push([name(e.target, window), name(e.currentTarget, window), e.eventPhase].join());
  for (const k of ['load', 'pagehide', 'unload', 'beforeunload', 'pageshow']) { addEventListener(k, hear); const e = new Event(k); dispatchEvent(e); w.push(name(e.target, window)); removeEventListener(k, hear); }
  out.made = w.join(' ');
  return out;
})()

(() => {
  // What a window knows elements by, while they come, go and change.
  const out = {}, box = document.body.appendChild(document.createElement('div'));
  const show = (v) => v === undefined ? 'undefined' : v === window ? 'window' : v instanceof HTMLCollection ? `list ${[...v].map((e) => e.localName + (e.id && '#' + e.id)).join('+')}` : v?.localName ?? String(v);
  const see = (...names) => names.map((n) => `${n}: ${show(window[n])} ${n in window}`).join(' | ');
  box.innerHTML = '<p id=wa></p><form name=wb></form><img name=wc><embed name=wd><object name=we></object><a name=wf></a><input name=wg><div name=wh></div><iframe name=wi></iframe><svg id=wj name=wk></svg><p id=wl></p><p id=wl></p><img name=wl><form id=wm name=wm></form>';
  out.markup = see('wa', 'wb', 'wc', 'wd', 'we', 'wf', 'wg', 'wh', 'wi', 'wj', 'wk', 'wl', 'wm');
  const img = box.querySelector('img'), p = box.querySelector('p');
  img.name = 'wn'; p.id = 'wo'; out.renamed = see('wa', 'wc', 'wn', 'wo');
  img.removeAttribute('name'); p.removeAttribute('id'); out.bare = see('wn', 'wo');
  img.setAttribute('name', 'wp'); img.id = 'wp'; out.both = see('wp'); p.id = 'wp'; out.two = see('wp');
  img.remove(); out.gone = see('wp'); box.prepend(img); out.back = see('wp');
  const late = document.createElement('form'); late.name = 'wq'; out.loose = see('wq'); box.append(late); out.added = see('wq'); out.copied = (box.append(late.cloneNode()), see('wq'));
  const t = document.createElement('template'); t.innerHTML = '<img name=wr><p id=ws></p>'; box.append(t); out.template = see('wr', 'ws'); box.append(t.content.cloneNode(true)); out.cloned = see('wr', 'ws');
  const host = box.appendChild(document.createElement('div')); host.attachShadow({ mode: 'open' }).innerHTML = '<img name=wt><p id=wu></p>'; out.shadow = see('wt', 'wu');
  const other = document.implementation.createHTMLDocument(''); other.body.innerHTML = '<img name=wv><p id=ww></p>'; out.elsewhere = see('wv', 'ww'); box.append(...other.body.childNodes); out.adopted = see('wv', 'ww');
  window.wv = 5; out.written = see('wv'); delete window.wv; out.deleted = see('wv');
  box.remove(); out.empty = see('wa', 'wb', 'wl', 'wp', 'wq', 'wr', 'ws', 'wv');
  return out;
})()

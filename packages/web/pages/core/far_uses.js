(async () => {
  // `<use>` of an element in another file.
  const out = {}, SVG = 'http://www.w3.org/2000/svg', XLINK = 'http://www.w3.org/1999/xlink', heard = [];
  const box = (u) => { const b = u.getBBox(); return [b.x, b.y, b.width, b.height].join(); };
  const use = (href, id) => { const s = document.createElementNS(SVG, 'svg'), u = document.createElementNS(SVG, 'use'); s.setAttribute('width', 48); s.setAttribute('height', 48); u.id = id; for (const k of ['load', 'error']) u.addEventListener(k, (e) => heard.push(`${k} ${id} ${e.bubbles}`)); if (href !== null) u.setAttribute('href', href); s.append(u); document.body.append(s); return u; };
  const settle = () => new Promise((d) => setTimeout(d, 60));
  const file = new URL('sprite.svg', document.baseURI).href, name = '/sprite.svg';
  const made = { plain: use(name + '#plain', 'plain'), group: use(name + '#group', 'group'), whole: use(name, 'whole'), none: use(name + '#nobody', 'none'), full: use(file + '#leaf', 'full'), missing: use('/missing.svg#a', 'missing'), page: use('/service.js#a', 'page'), data: use(`data:image/svg+xml,<svg xmlns='${SVG}'><rect id='r' width='5' height='5'/></svg>#r`, 'data'), away: use('http://127.0.0.1:1/x.svg#a', 'away') };
  out.before = Object.entries(made).map(([k, u]) => k + ' ' + box(u)).join(' | ');
  await settle(); await settle();
  out.after = Object.entries(made).map(([k, u]) => k + ' ' + box(u)).join(' | '); out.heard = heard.splice(0).sort().join(' | ');
  out.entries = performance.getEntriesByType('resource').filter((e) => /^http.*svg/.test(e.name)).map((e) => [e.name.replace(location.origin, '').slice(0, 30), e.initiatorType, e.responseStatus].join()).sort().join(' | ');
  const u = made.plain, tell = (what) => { (out.changes ??= []).push(what + ' ' + box(u)); };
  u.setAttribute('href', name + '#group'); tell('elsewhere in it');
  u.setAttributeNS(XLINK, 'xlink:href', name + '#leaf'); tell('xlink beside href');
  u.removeAttribute('href'); tell('xlink alone');
  const near = document.createElementNS(SVG, 'rect'); near.id = 'near'; near.setAttribute('width', 3); near.setAttribute('height', 4); made.whole.parentNode.append(near);
  u.setAttribute('href', '#near'); tell('of the page'); u.setAttribute('href', location.pathname + '#near'); tell('of the page by its name');
  u.setAttribute('href', ''); tell('empty'); u.setAttribute('href', name + '#leaf'); tell('back');
  await settle(); out.changing = heard.splice(0).join(' | ');
  const late = use(name + '#leaf', 'late'); use('/missing.svg#b', 'missed'); use(name + '#nobody', 'nobody'); out.late = box(late) + ' ' + heard.join(); await settle(); out.later = heard.splice(0).sort().join(' | ');
  // What is in the file is nobody's: no element of it is seen from here.
  out.seen = [document.getElementById('leaf'), document.querySelector('symbol'), u.childNodes.length, u.shadowRoot, u.instanceRoot, u.href.baseVal === name + '#leaf'].map(String).join();
  // New ones of a file that is here, however they come.
  const d = document.createElement('div'); d.innerHTML = `<svg><use href="${name}#leaf"/></svg>`; document.body.append(d); out.markup = box(d.querySelector('use')); out.copy = box(document.body.appendChild(d.cloneNode(true)).querySelector('use'));
  const t = document.createElement('template'); t.innerHTML = d.innerHTML; out.template = box(document.body.appendChild(t.content.cloneNode(true).firstChild).querySelector('use')); out.imported = box(document.body.appendChild(document.importNode(t.content, true).firstChild).querySelector('use'));
  const host = document.createElement('div'); document.body.append(host); host.attachShadow({ mode: 'open' }).innerHTML = d.innerHTML; out.shadow = box(host.shadowRoot.querySelector('use'));
  // Styles of the page say nothing in it, but what the element has is inherited.
  const style = document.createElement('style'); style.textContent = 'path { d: path("M0 0h90v90z") !important }'; document.head.append(style); out.styled = box(u); style.remove();
  return out;
})()

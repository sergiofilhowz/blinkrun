(() => {
  // What an element was made as, by `is`: written, copied, imported, and asked by :defined.
  const out = {}, d = document;
  class P extends HTMLParagraphElement { constructor() { super(); this.made = 1; } } customElements.define('k-p', P, { extends: 'p' }); customElements.define('k-a', class extends HTMLElement {});
  const show = (e) => `${e.outerHTML} ${e.getAttribute('is')} ${e.matches(':defined')} ${e.made || 0}`;
  const box = d.createElement('div'); d.body.append(box);
  out.created = show(d.createElement('p', { is: 'k-p' })); out.nobody = show(d.createElement('p', { is: 'k-none' })); out.empty = show(d.createElement('p', { is: '' })); out.other = show(d.createElement('b', { is: 'k-p' }));
  out.constructed = show(new P()); out.ns = show(d.createElementNS('http://www.w3.org/1999/xhtml', 'p', { is: 'k-p' }));
  const said = d.createElement('p'); said.setAttribute('is', 'k-p'); out.said_later = show(said);
  const twice = d.createElement('p', { is: 'k-p' }); twice.className = 'c'; out.first = show(twice); twice.setAttribute('is', 'k-none'); out.over = show(twice); twice.removeAttribute('is'); out.off = show(twice);
  box.innerHTML = '<p is=k-p>1</p><p is=k-none>2</p><p is>3</p><k-a></k-a><k-b></k-b><font-face></font-face><missing-glyph></missing-glyph><annotation-xml></annotation-xml>'; out.markup = [...box.children].map(show).join(' | ');
  out.cloned = [...box.cloneNode(true).children].map(show).join(' | '); out.clone_of_made = show(twice.cloneNode()); out.clone_nobody = show(d.createElement('p', { is: 'k-none' }).cloneNode());
  const t = d.createElement('template'); t.innerHTML = '<p is=k-p></p><p is=k-none></p><k-a></k-a>'; out.template = [...t.content.children].map(show).join(' | '); out.imported = [...d.importNode(t.content, true).children].map(show).join(' | '); out.copied = [...t.content.cloneNode(true).children].map(show).join(' | ');
  const far = d.implementation.createHTMLDocument(''), q = far.createElement('p', { is: 'k-p' }); out.far = show(q); out.adopted = (box.append(q), show(q)); out.far_import = show(d.importNode(far.createElement('p', { is: 'k-p' })));
  const wait = box.appendChild(d.createElement('p', { is: 'k-late' })), text = box.appendChild(d.createElement('p')); text.setAttribute('is', 'k-late'); out.waits = show(wait);
  customElements.define('k-late', class extends HTMLParagraphElement { constructor() { super(); this.made = 2; } }, { extends: 'p' }); out.came = `${show(wait)} | ${show(text)}`;
  out.xml = new XMLSerializer().serializeToString(d.createElement('p', { is: 'k-p' }));
  const x = new DOMParser().parseFromString('<p xmlns="http://www.w3.org/1999/xhtml" is="k-p"/>', 'text/xml').documentElement; out.xhtml = `${x.matches(':defined')} ${d.importNode(x).made}`;
  box.remove(); return out;
})()

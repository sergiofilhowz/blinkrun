(async () => {
  const calls = []; const out = {};
  class X extends HTMLElement { connectedCallback() { calls.push('connected'); } disconnectedCallback() { calls.push('disconnected'); } adoptedCallback(a, b) { calls.push(`adopted ${name(a)} ${name(b)}`); } }
  customElements.define('x-x', X);
  const t = document.createElement('template'); const td = t.content.ownerDocument; const other = document.implementation.createHTMLDocument('');
  const name = (d) => d === document ? 'main' : d === td ? 'template' : d === other ? 'other' : '?';
  const take = () => calls.splice(0).join(', ');
  const x = document.createElement('x-x'); t.content.append(x); out.into = take(); out.owner = name(x.ownerDocument);
  document.body.append(t); out.inserted = take();
  other.body.append(t.content); out.other = take();
  document.body.append(x); out.back = take();
  const host = document.createElement('div'); const root = host.attachShadow({ mode: 'open' }); const y = document.createElement('x-x'); root.append(y); document.body.append(host); out.shadow = take();
  document.documentElement.append(root); out.moved = take(); out.place = y.parentNode?.nodeName;
  const t2 = document.createElement('template'); t2.innerHTML = '<x-x></x-x>'; out.parsed = take(); const z = t2.content.firstChild; out.kind = z instanceof X; document.body.append(t2.content); out.used = take(); out.kind2 = z instanceof X;
  return out;
})()

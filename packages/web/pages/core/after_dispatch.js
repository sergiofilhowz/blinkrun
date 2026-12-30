(async () => {
  const out = {};
  const tree = (name, mode = 'open') => { const host = document.createElement('div'); host.id = name; const root = host.attachShadow({ mode }); root.innerHTML = `<p id=${name}-p><b id=${name}-b></b></p>`; document.body.append(host); return { host, root, p: root.firstChild, b: root.querySelector('b') }; };
  const one = tree('one'), two = tree('two', 'closed'), nested = tree('nested');
  const inner = document.createElement('span'); inner.id = 'inner'; nested.p.append(inner); const deep = inner.attachShadow({ mode: 'open' }); deep.innerHTML = '<u id=deep></u>';
  const plain = document.createElement('div'); plain.id = 'plain'; document.body.append(plain);
  const slotted = document.createElement('em'); slotted.id = 'slotted'; one.host.append(slotted); one.p.append(document.createElement('slot'));
  const name = (it) => (it === null ? 'null' : it === window ? 'window' : it.id || it.nodeName);
  const say = (e) => `${name(e.target)} ${name(e.srcElement)} ${e.relatedTarget === undefined ? '-' : name(e.relatedTarget)} ${name(e.currentTarget)} ${e.eventPhase} ${e.composedPath().length}`;
  const kinds = { b: one.b, closed: two.b, deep: deep.firstChild, plain, slotted };
  const relatives = { none: null, plain, b: one.b, p: one.p, closed: two.b, deep: deep.firstChild };
  let turn = 0;
  for (const heard of [false, true]) for (const [k, it] of Object.entries(kinds)) for (const [r, related] of Object.entries(relatives)) for (const flags of ['', 'bubbles', 'composed', 'bubbles composed']) {
    const type = `x${turn++}`;
    if (heard) document.addEventListener(type, () => {});
    const e = new MouseEvent(type, { bubbles: flags.includes('bubbles'), composed: flags.includes('composed'), relatedTarget: related });
    it.dispatchEvent(e);
    const key = `${heard ? 'heard' : 'unheard'} ${k} ${r}`;
    out[key] = (out[key] ? out[key] + ' | ' : '') + say(e);
  }
  // Stopped half way, and sent again.
  const e = new MouseEvent('again', { bubbles: true, composed: true, relatedTarget: two.b });
  one.p.addEventListener('again', (e) => e.stopPropagation(), { once: true });
  one.b.dispatchEvent(e); out.stopped = say(e);
  const reached = []; for (const it of [two.b, two.host, document]) it.addEventListener('again', (e) => reached.push(name(e.currentTarget)));
  two.b.dispatchEvent(e); out.again = `${reached} ${say(e)}`;
  // Looked at within the last listener, then later.
  const seen = []; let kept;
  window.addEventListener('late', (e) => { kept = e; seen.push(say(e)); }, { once: true });
  one.b.dispatchEvent(new Event('late', { bubbles: true, composed: true })); await 0; out.late = `${seen} then ${say(kept)}`;
  one.b.addEventListener('inside', (e) => { kept = e; });
  one.b.dispatchEvent(new Event('inside')); out.inside = say(kept);
  const other = document.createElement('div').attachShadow({ mode: 'open' }); const e2 = new Event('root'); other.dispatchEvent(e2); out.root = say(e2);
  return out;
})()

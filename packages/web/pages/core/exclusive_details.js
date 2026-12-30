(async () => {
  const out = {};
  const box = document.createElement('div'); document.body.append(box);
  const open = (of = box) => [...of.querySelectorAll('details')].map((d) => +d.open).join('');
  const later = () => new Promise((done) => setTimeout(done, 30));
  const text = '<details name=a open id=x></details><details name=a id=y></details><details open name=a id=z></details><details open id=w></details><details name=b open></details>';
  box.innerHTML = text; out.markup = open();
  const t = document.createElement('template'); t.innerHTML = text; out.template = open(t.content);
  const loose = document.createElement('div'); loose.innerHTML = text; out.loose = open(loose);
  box.innerHTML = '<details name=a open></details>'; box.append(loose.firstChild); out.entered = open();
  box.innerHTML = '';
  const made = ['1', '2', '3'].map(() => { const d = document.createElement('details'); d.name = 'a'; d.open = true; return d; });
  const f = new DocumentFragment(); f.append(...made); out.fragment = open(f); box.append(f); out.appended = open();
  box.innerHTML = '<details name=a open id=x></details>'; const told = [];
  box.insertAdjacentHTML('beforeend', '<details name=a open id=y></details>'); out.adjacent = open();
  for (const d of box.children) d.ontoggle = (e) => told.push(e.target.id + e.oldState + e.newState);
  await later(); out.told = told.join();
  box.innerHTML = '<details open></details>'; const copy = box.cloneNode(true); out.copy = open(copy);
  // The range of the selection is another one after each call.
  box.innerHTML = '<p>one</p>'; const s = getSelection(), p = box.firstChild, one = p.firstChild; let changes = 0;
  await later(); document.addEventListener('selectionchange', () => changes++);
  const calls = { collapse: () => s.collapse(one, 1), extend: () => s.extend(one, 1), extendOn: () => s.extend(one, 2), extendSame: () => s.extend(one, 2), base: () => s.setBaseAndExtent(one, 1, one, 2), all: () => s.selectAllChildren(p), allAgain: () => s.selectAllChildren(p), start: () => s.collapseToStart(), startAgain: () => s.collapseToStart(), modify: () => s.modify('move', 'forward', 'character') };
  for (const [n, call] of Object.entries(calls)) { const was = s.rangeCount ? s.getRangeAt(0) : null; changes = 0; call(); const now = s.getRangeAt(0); await later(); out['range ' + n] = `${was === now} ${now === s.getRangeAt(0)} ${changes}`; }
  const mine = document.createRange(); mine.selectNodeContents(one); s.removeAllRanges(); s.addRange(mine); out['range added'] = String(s.getRangeAt(0) === mine);
  changes = 0; s.setBaseAndExtent(one, 0, one, 3); await later(); out['range added same'] = `${s.getRangeAt(0) === mine} ${changes}`;
  return out;
})()

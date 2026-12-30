(() => { const out = {}; const st = document.createElement('style'); document.head.append(st); const box = document.createElement('div'); document.body.append(box); box.innerHTML = '<ul><li id=a><i id=b>text</i></ul>'; const a = box.querySelector('#a'), b = box.querySelector('#b');
const n = () => [a.getAnimations().length, a.getAnimations({ subtree: true }).length, a.getAnimations({ pseudoElement: '::before' }).length, document.getAnimations().length].join(' ');
const mk = (e, p) => { const x = e.animate({ opacity: [0, 1] }, { duration: 1000, pseudoElement: p }); x.pause(); return x; };
let x = mk(a, '::before'); out.missing = n(); x.cancel(); out.canceled = n();
st.textContent = '#a::before{content:"a"}'; x = mk(a, '::before'); out.made = n(); st.textContent = ''; out['made gone'] = n(); x.cancel(); st.textContent = '';
x = mk(b, '::before'); out['child missing'] = n(); x.cancel(); x = mk(a, '::first-line'); out.line = n(); x.cancel(); x = mk(a, '::-webkit-scrollbar'); out.bar = n(); x.cancel(); x = mk(a, '::marker'); out.marker = n(); x.cancel(); x = mk(a, '::backdrop'); out.backdrop = n(); x.cancel();
x = mk(b, '::marker'); out['no marker'] = n(); x.cancel(); b.style.display = 'none'; x = mk(b, '::before'); out['none'] = n(); x.cancel(); x = mk(b); out['none self'] = n(); x.cancel();
const d = document.createElement('p'); x = mk(d, '::before'); out.detached = n(); box.append(d); out.attached = n(); d.remove(); out.removed = n(); x.cancel();
box.remove(); st.remove(); return out; })()

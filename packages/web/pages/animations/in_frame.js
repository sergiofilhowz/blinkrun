(async () => { const out = {}; document.body.innerHTML = '<style>.t{transition:opacity 2s linear;opacity:.2}.t.to{opacity:.8}</style><div id=a class=t>x</div><div id=b class=t>x</div><div id=c class=t>x</div>';
const log = []; const t0 = performance.now(); document.addEventListener('transitionend', (e) => log.push('end ' + e.target.id));
const go = (id) => { const t = document.getElementById(id); getComputedStyle(t).opacity; t.classList.add('to'); const l = document.getAnimations().filter((x) => x.effect.target === t); log.push(id + l.length + ' ' + l[0].pending); for (const f of [.5, 1]) { l[0].currentTime = 2000 * f; getComputedStyle(t).opacity; } log.push(l[0].playState + ' ' + l[0].pending); return l[0]; };
const raf = () => new Promise((r) => requestAnimationFrame(r)); const wait = (n) => new Promise((r) => setTimeout(r, n));
go('a'); await wait(100); out.a = log.splice(0).join(', ');
document.addEventListener('transitionend', () => requestAnimationFrame(() => go('b')), { once: true });
document.getElementById('a').classList.remove('to'); getComputedStyle(a).opacity; document.getAnimations()[0].finish(); await wait(200); out.b = log.splice(0).join(', ');
await raf(); go('c'); await wait(100); out.c = log.splice(0).join(', ');
return out; })()

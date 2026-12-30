(async () => { const out = {}; document.body.innerHTML = `<style>.t{transition-property:background-color,color;transition-duration:100s;transition-timing-function:steps(2,start);background-color:white;color:green} @starting-style{.t{background-color:black}} .t.red{background-color:red}
.p::before{content:"";transition:background-color 100s steps(2,start);background-color:white} @starting-style{.p::before{background-color:black}} .p.red::before{background-color:red}
.n{transition:background-color 100s steps(2,start);background-color:green} @starting-style{.n{display:none;background-color:red}}
.b{transition:background-color 100s steps(2,start), display 100s allow-discrete;background-color:green;display:none} .b.on{display:block} @starting-style{.b.on{background-color:red}}</style><div id=a class=t></div><div id=p class=p></div><div id=n class=n></div><div id=b class=b></div>`;
const raf = async (n = 2) => { for (let i = 0; i < n; i++) await new Promise((r) => requestAnimationFrame(r)); };
const bg = (e, p) => getComputedStyle(e, p).backgroundColor + ' ' + document.getAnimations().filter((x) => x.effect.target === e).length;
const $ = (i) => document.getElementById(i); const log = [];
document.addEventListener('transitioncancel', (e) => log.push(e.target.id + e.pseudoElement + e.propertyName));
await raf(); out.first = [bg($('a')), bg($('p'), '::before'), bg($('n')), bg($('b'))].join(' | ');
const a = $('a'), p = $('p'), n = $('n'), b = $('b'); const all = [a, p, n, b];
for (const e of all) { e.style.display = 'none'; e.classList.add('red'); } out.none = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | ');
for (const e of all) e.classList.remove('red'); out.none2 = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | ');
await raf(); out.c1 = log.splice(0).join(); for (const e of all) e.style.display = 'block'; await raf(); out.shown = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | ');
for (const e of all) e.remove(); out.gone = [bg(a), bg(p, '::before')].join(' | ') + document.getAnimations().length; await raf(); out.c2 = log.splice(0).join(); for (const e of all) document.body.append(e); await raf(); out.back = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | ');
for (const e of all) e.remove(); for (const e of all) document.body.append(e); out.at_once = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | '); await raf(); out.at_once2 = [bg(a), bg(p, '::before'), bg(n), bg(b)].join(' | '); out.c3 = log.splice(0).join();
b.style.display = ''; b.className = 'b'; await raf(); b.className = 'b on'; out.b1 = bg(b) + getComputedStyle(b).display; await raf(); out.b2 = bg(b); b.className = 'b'; out.b3 = bg(b) + getComputedStyle(b).display; b.style.display = 'none'; out.b4 = bg(b); await raf(); out.c4 = log.splice(0).join();
a.style.display = 'none'; await raf(); a.style.display = ''; out.a5 = bg(a); a.style.display = 'none'; out.a6 = bg(a); a.style.display = 'block'; out.a7 = bg(a);
const w = document.createElement('div'); w.append(a); document.body.append(w); out.moved = bg(a); await raf(); out.moved2 = bg(a);
w.style.display = 'none'; out.w1 = bg(a); w.style.display = ''; out.w2 = bg(a); w.attachShadow({ mode: 'open' }); out.w3 = bg(a); w.shadowRoot.innerHTML = '<slot></slot>'; out.w4 = bg(a); await raf(); out.w5 = bg(a);
return out; })()

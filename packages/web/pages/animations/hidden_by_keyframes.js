(async () => {
  const out = {};
  const s = document.createElement('style'); document.head.append(s);
  s.textContent = `@keyframes a { 0% { display: none } 100% { display: inline } } @keyframes b { 0% { display: none } 100% { display: none } } @keyframes c { 0% { display: none } 100% { display: block } } @keyframes d { from { opacity: 0 } }
   @keyframes f { 0% { --display: none } 100% { --display: none } }
   .a { animation: a 1s infinite } .b { animation: b 1s infinite } .c { animation: c 1s infinite } .d { animation: d 1s infinite } .v { display: var(--display, block) } .f { animation: f 1s infinite }`;
  const frame = () => new Promise(requestAnimationFrame);
  for (const [n, cls, base] of [['a', 'a', ''], ['b', 'b', ''], ['c', 'c', ''], ['c from none', 'c', 'none'], ['b from none', 'b', 'none'], ['d', 'd', ''], ['d from none', 'd', 'none'], ['f', 'v f', '']]) {
    const e = document.createElement('div'); e.innerHTML = '<p>x</p>'; document.body.append(e);
    let started = 0, canceled = 0; e.addEventListener('animationstart', () => started++); e.addEventListener('animationcancel', () => canceled++);
    if (base) e.style.display = base;
    await frame(); e.className = cls; const at = [getComputedStyle(e).display]; await frame(); await frame(); at.push(getComputedStyle(e).display, e.getAnimations().length, e.offsetHeight > 0);
    await new Promise(r => setTimeout(r, 700)); at.push(getComputedStyle(e).display, e.getAnimations().length, e.offsetHeight > 0, started, canceled);
    if (base) { e.style.display = 'block'; await frame(); await frame(); at.push(getComputedStyle(e).display, e.getAnimations().length); e.style.display = 'none'; await frame(); await frame(); at.push(getComputedStyle(e).display, e.getAnimations().length, started, canceled); }
    out[n] = at.join(); e.remove();
  }
  for (const [n, f, base] of [['w nn', ['none', 'none'], ''], ['w nb', ['none', 'block'], ''], ['w bn', ['block', 'none'], ''], ['w ib', ['inline', 'flex'], ''], ['w nb none', ['none', 'block'], 'none'], ['w bb none', ['block', 'block'], 'none']]) {
    const e = document.createElement('div'); e.innerHTML = '<p>x</p>'; document.body.append(e); e.style.display = base;
    const x = e.animate({ display: f }, 1000); x.pause(); const at = [];
    for (const t of [-1, 0, 1, 300, 600, 999, 1000]) { x.currentTime = t; at.push(getComputedStyle(e).display + (e.offsetHeight > 0 ? '+' : '-')); await frame(); }
    x.currentTime = 0; await frame(); at.push(getComputedStyle(e).display); at.push(getComputedStyle(e.firstChild).display, getComputedStyle(e.firstChild).opacity); 
    x.effect.updateTiming({ fill: 'both' }); x.currentTime = -1; at.push(getComputedStyle(e).display); x.currentTime = 1000; at.push(getComputedStyle(e).display);
    out[n] = at.join(); x.cancel(); out[n] += ' ' + getComputedStyle(e).display; e.remove();
  }
  s.remove(); return out;
})()

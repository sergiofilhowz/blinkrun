(async () => {
  const out = {};
  const s = document.createElement('style'); document.head.append(s);
  s.textContent = `@keyframes a { from { left: 1px } } .a { animation: a 1s } .t { transition: left 1s; left: 0 } .t.u { left: 100px }`;
  const frame = () => new Promise(requestAnimationFrame);
  for (const wait of [0, 1, 2, 3]) for (const cls of ['a', 't']) for (const what of ['null', 'other', 'cancel', 'finish']) {
    const e = document.createElement('div'); document.body.append(e); const got = [];
    for (const n of ['animationstart', 'animationend', 'animationcancel', 'animationiteration', 'transitionrun', 'transitionstart', 'transitionend', 'transitioncancel']) e.addEventListener(n, x => got.push(n.replace('animation', 'a-').replace('transition', 't-') + Math.round(x.elapsedTime * 10) / 10));
    if (cls === 't') { e.className = 't'; getComputedStyle(e).left; e.className = 't u'; } else e.className = 'a';
    const x = e.getAnimations()[0]; if (wait) await x.ready; for (let i = 1; i < wait; i++) await frame();
    if (what === 'null') x.effect = null; else if (what === 'other') x.effect = new KeyframeEffect(e, { left: ['1px', '2px'] }, 5000); else x[what]();
    await frame(); await frame(); await frame();
    out[`${wait} ${cls} ${what}`] = got.join() + ' ' + x.playState + ' ' + e.getAnimations().length; e.remove();
  }
  s.remove(); return out;
})()

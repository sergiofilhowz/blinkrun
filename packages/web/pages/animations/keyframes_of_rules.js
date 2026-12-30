(() => {
  const out = {};
  const s = document.createElement('style'); document.head.append(s);
  const e = document.createElement('div'); document.body.append(e);
  const go = (n, frames, css = '') => { s.textContent = `@keyframes a { ${frames} } #q { animation: a 1s; ${css} }`; e.id = 'q'; out[n] = JSON.stringify(e.getAnimations()[0].effect.getKeyframes().map(({ offset, easing, composite, computedOffset, ...o }) => Object.fromEntries(Object.entries(o).sort()))); };
  for (const t of ['translate(100px)', 'translate(100px, 0px)', 'translate(100px, 5px)', 'translate(1em)', 'translate(10%)', 'translate(calc(10% + 1em))', 'rotate(1turn)', 'scale(2)', 'scale(2, 2)', 'translate3d(1px, 2px, 0)', 'translateX(1in) rotate(100grad)', 'perspective(1em)', 'none', 'var(--t)', 'var(--no)', 'translate(var(--u))', 'scale(50%)', 'rotate3d(1, 0, 0, 10deg)']) go('tr ' + t, `to { transform: ${t} }`, '--t: translate(2em); --u: 3em;');
  go('own chain', 'from { --x: var(--z); left: var(--x) }', '--z: 9px');
  go('own chain 2', 'from { --z: 4px; left: var(--x) }', '--x: var(--z)');
  go('colors', 'from { color: currentcolor; background-color: hsl(120, 100%, 50%); border-top-color: currentcolor } to { color: CanvasText; background-color: color-mix(in srgb, red, blue) }');
  go('fonts', 'from { font-size: 2em; line-height: 2; width: 1em; font-weight: bolder } to { font-size: larger; height: 50% }');
  go('filters', 'from { filter: blur(1em) drop-shadow(1px 1px red); clip-path: inset(1em); box-shadow: 1em 1em; translate: 1em; rotate: 1turn; scale: 2 2 } to { background-image: linear-gradient(red, blue) }');
  go('wide', 'from { left: inherit; color: unset } to { left: initial; color: inherit }');
  go('short', 'from { margin: 1em; border: 1px solid red } to { background: red; font: 12px serif }');
  go('logical', 'from { margin-inline-start: 1px } to { margin-left: 2px }');
  e.remove(); s.remove(); return out;
})()

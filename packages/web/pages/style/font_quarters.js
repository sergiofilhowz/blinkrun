// Weights, widths and slants in quarters.
(() => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  for (const [p, vs] of [['font-weight', ['450.3', '450.25', '1.1', '999.99', 'calc(450.3)', '0.5', '1000.4']], ['font-stretch', ['50.3%', '50.1%', '99.9%', '100.2%', 'calc(30% * 0.9999999)', '0.1%', '0%', '1000%', '30%', '33.33%', '20000%']], ['font-style', ['oblique 10.3deg', 'oblique 10.1deg', 'oblique -10.3deg', 'oblique 89.9deg', 'oblique 0.1deg', 'oblique 14.01deg', 'oblique 0.2rad', 'oblique 90deg', 'oblique 91deg', 'oblique', 'oblique 14deg', 'oblique 13.99deg', 'italic', 'oblique calc(7deg * 2)', 'oblique calc(100deg * 2)', 'oblique 0deg']]])
    for (const v of vs) { e.style.cssText = `${p}:${v}`; const s = getComputedStyle(e); out[`${p} ${v}`] = e.style.cssText + ' ' + s.getPropertyValue(p) + ' ' + s.font; }
  for (const [p, a, b] of [['fontStyle', 'oblique 10deg', 'italic'], ['fontStyle', 'oblique 21deg', 'italic'], ['fontStyle', 'normal', 'italic'], ['fontStyle', 'oblique', 'normal'], ['fontStyle', 'oblique 14deg', 'oblique 30deg'], ['fontStyle', 'normal', 'oblique 30deg'], ['fontWeight', 400, 451], ['fontStretch', '50%', '61%'], ['fontStyle', 'oblique 10deg', 'oblique 21deg']]) { const x = e.animate({ [p]: [a, b] }, 1000); x.pause(); x.currentTime = 333; out[p + a + b] = getComputedStyle(e)[p]; x.cancel(); }
  e.remove();
  return out;
})()

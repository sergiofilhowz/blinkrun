(() => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  for (const s of ['After', 'Before', 'Inside']) for (const v of ['auto', 'avoid', 'avoid-column', 'avoid-page', 'column', 'left', 'page', 'recto', 'right', 'verso', 'always', 'inherit', 'var(--x)']) {
    e.style['break' + s] = v; const c = getComputedStyle(e);
    out[`break${s} ${v}`] = ['pageBreak' + s, 'webkitColumnBreak' + s].map(p => `${e.style[p]}/${c[p]}`).join(' | ') + ' ' + e.style.cssText; e.style.cssText = '';
    for (const p of ['page-break-', '-webkit-column-break-']) { e.style.setProperty(p + s.toLowerCase(), v, 'important'); out[`${p}${s} ${v}`] = e.style.cssText + ' ' + e.style.getPropertyValue(p + s.toLowerCase()) + ' ' + CSS.supports(p + s.toLowerCase(), v); e.style.cssText = ''; }
  }
  for (const v of ['"zzzz" 1, "aaaa" 2', '"zzzz" 1', '"aaaa" 1, "aaaa" 1', '"zzzz" 1, "aaaa" 2, "mmmm" 3, "zzzz" 1', '"ital" 1, "wght" 2', '"wght" 2, "ital" 1', 'normal']) {
    e.style.fontVariationSettings = v; out['fvs ' + v] = getComputedStyle(e).fontVariationSettings; e.style.cssText = '';
    e.style.fontFeatureSettings = v; out['ffs ' + v] = getComputedStyle(e).fontFeatureSettings; e.style.cssText = '';
    e.style.font = '16px serif'; e.style.cssText += `;font-feature-settings:${v}`; e.style.cssText = '';
  }
  e.remove();
  return out;
})()

(() => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  const at = (frames, t, props) => { const x = e.animate(frames, 1000); x.pause(); x.currentTime = t; const s = getComputedStyle(e); const r = props.map(p => s[p]).join(' | ') + ' keys ' + JSON.stringify(x.effect.getKeyframes().map(k => ({ ...k, offset: undefined, computedOffset: undefined, easing: undefined, composite: undefined }))); x.cancel(); return r; };
  for (const p of ['pageBreakAfter', 'pageBreakBefore', 'pageBreakInside', 'webkitColumnBreakAfter', 'webkitColumnBreakInside', 'breakAfter', 'breakInside']) for (const v of ['always', 'left', 'avoid', 'page', 'column', 'auto']) {
    out[`${p} ${v}`] = at({ [p]: [v, 'auto'] }, 0, [p, 'breakAfter', 'breakBefore', 'breakInside']);
    e.style[p] = v; out[`style ${p} ${v}`] = getComputedStyle(e)[p] + ' ' + e.style.cssText; e.style.cssText = '';
  }
  for (const v of ['"wght" 1, "wdth" 2, "wght" 3', '"wdth" 1, "wght" 1.1, "wdth" 2', '"b" 1, "abcd" 2', '"abcd" 1, "ABCD" 3, "abcd" 2']) {
    e.style.fontVariationSettings = v; out['fvs ' + v] = getComputedStyle(e).fontVariationSettings + ' / ' + e.style.fontVariationSettings; e.style.cssText = '';
    e.style.fontFeatureSettings = v; out['ffs ' + v] = getComputedStyle(e).fontFeatureSettings + ' / ' + e.style.fontFeatureSettings; e.style.cssText = '';
  }
  for (const [a, b] of [['"wdth" 1, "wght" 1.1, "wdth" 5', '"wdth" 5, "wght" 1.5, "wdth" 9'], ['"wdth" 1, "wght" 1', '"wght" 2, "wdth" 2'], ['"wdth" 1', 'normal'], ['"wdth" 1, "wdth" 1', '"wdth" 2']]) out[`fvs ${a} > ${b}`] = [0, 250, 750].map(t => at({ fontVariationSettings: [a, b] }, t, ['fontVariationSettings']).split(' keys')[0]).join(' | ');
  for (const f of ['monospace', 'cursive', 'monospace, serif', 'serif'])
    for (const v of ['medium', 'initial', 'large', 'larger', 'inherit', '1em', 'unset']) {
      const o = document.createElement('div'); document.body.append(o); o.append(e); o.style.fontFamily = f;
      out[`size ${f} ${v}`] = at([{ fontSize: v }, { fontSize: v }], 500, ['fontSize']).split(' keys')[0]; 
      o.style.fontFamily = ''; e.style.fontFamily = f; out[`own size ${f} ${v}`] = at([{ fontSize: v }, { fontSize: v }], 500, ['fontSize']).split(' keys')[0]; e.style.cssText = '';
      out[`both ${f} ${v}`] = at([{ fontSize: v, fontFamily: f }, { fontSize: v, fontFamily: f }], 500, ['fontSize']).split(' keys')[0];
      document.body.append(e); o.remove();
    }
  for (const p of ['textOrientation', 'writingMode', 'direction', 'viewTimelineName', 'contain', 'willChange', 'containerType', 'unicodeBidi', 'position', 'display', 'interpolateSize', 'timelineScope', 'scrollTimelineName', 'anchorName', 'textCombineUpright', 'viewTransitionName', 'overlay']) {
    const s = document.createElement('style'); const v = { textOrientation: 'upright', writingMode: 'vertical-rl', direction: 'rtl', viewTimelineName: '--a', contain: 'paint', willChange: 'top', containerType: 'size', unicodeBidi: 'embed', position: 'absolute', display: 'flex', interpolateSize: 'allow-keywords', timelineScope: '--a', scrollTimelineName: '--b', anchorName: '--c', textCombineUpright: 'all', viewTransitionName: 'x', overlay: 'auto' }[p];
    s.textContent = `@keyframes k { from, to { ${p.replace(/[A-Z]/g, c => '-' + c.toLowerCase())}: ${v} } }`; document.head.append(s);
    e.style.animation = 'k 10s'; out['rule ' + p] = getComputedStyle(e)[p]; e.style.cssText = ''; s.remove();
  }
  e.remove();
  return out;
})()

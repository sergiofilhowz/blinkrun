(async () => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  const px = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';
  const px2 = 'data:image/gif;base64,R0lGODlhAQABAPAAAP8AAP///yH5BAAAAAAALAAAAAABAAEAAAICRAEAOw==';
  for (const p of ['mask', 'maskImage', 'webkitMaskImage', 'backgroundImage', 'background', 'borderImageSource', 'listStyleImage', 'webkitMaskBoxImageSource', 'borderImage', 'listStyle', 'webkitMaskBoxImage', 'content', 'shapeOutside', 'cursor'])
    for (const [n, a, b] of [['data', `url("${px}")`, `url("${px2}")`], ['gradient', 'linear-gradient(red, blue)', `url("${px}")`], ['none', 'none', `url("${px}")`], ['two', `url("${px}"), url("${px}")`, `url("${px2}"), url("${px2}")`]]) {
      const x = e.animate({ [p]: [a, b] }, 1000); x.pause();
      const at = [];
      for (const t of [0, 300, 600, 1000]) { x.currentTime = t; at.push(getComputedStyle(e)[p].replaceAll(px2, 'P2').replaceAll(px, 'P1')); }
      x.effect.getKeyframes();
      out[`${p} ${n}`] = at.join(' | '); x.cancel();
    }
  e.remove();
  return out;
})()

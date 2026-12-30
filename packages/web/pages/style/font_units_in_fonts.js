// Units of the font in the font's own properties count in the parent's.
(() => {
  const out = {};
  const root = document.createElement('div'); document.body.append(root);
  root.style.cssText = 'font:30px Arial';
  for (const u of ['em', 'ex', 'cap', 'ch', 'ic', 'lh', 'rem'])
    for (const [p, f] of [['font-weight', x => x], ['font-stretch', x => `calc(1% * ${x})`], ['font-style', x => `oblique calc(1deg * ${x})`], ['font-size-adjust', x => x]])
      for (const family of ['', 'font-family:Arial;', 'font-family:monospace;'])
        for (const size of ['font-size:10px;', '']) {
          const e = document.createElement('div'); root.append(e);
          e.style.cssText = `${size}${family}${p}:${f(`calc(tan(atan2(1${u}, 1px)))`)}`;
          out[`${p} ${u} ${family} ${size}`] = getComputedStyle(e).getPropertyValue(p);
        }
  root.remove();
  return out;
})()

(() => {
  // Colours taken from space to space.
  const o = {};
  // The last digits come of steps in 32 bits.
  const near = (text) => text.replace(/-?\d+\.\d+(?:e-\d+)?/g, (x) => (Math.abs(x) < 2 ? (+x).toFixed(3) : (+x).toFixed(2)).replace(/^-(0\.0+)$/, '$1'));
  const d = document.body.appendChild(document.createElement('div'));
  const colors = ['blue', '#c86432', 'white', 'color(display-p3 0.2 0.7 0.4)', 'color(a98-rgb 0.2 0.7 0.4)',
    'color(prophoto-rgb 0.2 0.7 0.4)', 'color(rec2020 0.2 0.7 0.4)', 'color(xyz-d50 0.2 0.3 0.4)',
    'color(xyz-d65 0.2 0.3 0.4)', 'lab(50 20 -30)', 'lch(50 20 130)', 'oklab(0.5 0.1 -0.05)', 'oklch(0.5 0.1 230)',
    'color(srgb-linear 0.2 0.7 0.4)', 'color(srgb 0.2 0.7 0.4)', 'color(display-p3-linear 0.2 0.7 0.4)'];
  const spaces = ['srgb', 'srgb-linear', 'display-p3', 'display-p3-linear', 'a98-rgb', 'prophoto-rgb', 'rec2020', 'xyz-d50', 'xyz-d65',
    'lab', 'lch', 'oklab', 'oklch', 'hsl', 'hwb'];
  for (const color of colors) for (const space of spaces) {
    d.style.color = '';
    d.style.color = `color-mix(in ${space}, ${color}, ${color})`;
    o[`${color} in ${space}`] = near(getComputedStyle(d).color);
  }
  return o;
})()

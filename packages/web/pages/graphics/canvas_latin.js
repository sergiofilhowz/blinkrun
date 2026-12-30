(async () => {
  // A text in Latin-1 is shaped as Latin from end to end: Liberation Serif then kerns two ones all on the first. Where the
  // ink of each letter begins.
  const o = {}, c = document.createElement('canvas').getContext('2d', { willReadFrequently: true });
  c.canvas.width = 700; c.canvas.height = 200;
  const inks = (t) => {
    c.clearRect(0, 0, 700, 200);
    c.font = '160px "Liberation Serif"';
    c.fillText(t, 20, 150);
    const d = c.getImageData(0, 0, 700, 200).data, at = [];
    for (let x = 0, was = false; x < 700; x++) {
      let on = false;
      for (let y = 0; y < 200 && !on; y++) on = d[4 * (y * 700 + x) + 3] > 60;
      if (on && !was) at.push(x);
      was = on;
    }
    return at.join() + ' of ' + Math.round(c.measureText(t).width * 100) / 100;
  };
  for (const t of ['11', '111', '1 11', '11.', 'é11', '11—', '—11', '1\u20ac11', '\u03b111', '1.11', 'V11']) o[t] = inks(t);
  return o;
})()

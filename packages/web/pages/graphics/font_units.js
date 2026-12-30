{
  ...(() => {
    const out = {};
    const box = document.createElement('div');
    document.body.append(box);
    for (const font of ['16px Arial', '16px Times New Roman', '20px monospace', 'bold 13px Arial', '16px "Noto Sans CJK JP"', 'italic 31px Georgia', '15px system-ui'])
      for (const unit of ['ch', 'ex', 'cap', 'ic', 'lh', 'em', 'rch', 'rex']) {
        box.style.cssText = `font: ${font}; width: 10${unit}`;
        out[`${font} ${unit}`] = getComputedStyle(box).width;
      }
    box.style.cssText = 'font: 16px Arial';
    box.innerHTML = '<p style="font-size: 2ch"><b style="font-size: 3ex; width: 4ch; display: block">x</b></p>';
    out['a size in ch'] = [getComputedStyle(box.firstChild).fontSize, getComputedStyle(box.querySelector('b')).fontSize, getComputedStyle(box.querySelector('b')).width];
    const c = document.createElement('canvas').getContext('2d');
    out.canvas = ['2ex Arial', '2cap Arial', '2ch Arial', '1.5em Arial'].map((font) => { c.font = '20px Arial'; c.font = font; return c.font; });
    box.remove();
    return out;
  })(),
}

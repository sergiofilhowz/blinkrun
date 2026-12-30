(() => { const out = {}; const e = document.createElement('div'); document.body.append(e);
 for (const g of ['-webkit-linear-gradient(red, blue)', '-webkit-repeating-linear-gradient(red, blue 10px)', '-webkit-linear-gradient(top, red, blue)', '-webkit-linear-gradient(left, red, blue)', '-webkit-linear-gradient(45deg, red, blue)', '-webkit-linear-gradient(top left, red, blue)', '-webkit-linear-gradient(left top, red, blue)', '-webkit-linear-gradient(bottom, red, blue 10%)'])
 { e.style.backgroundImage = g; out[g] = e.style.backgroundImage + ' / ' + getComputedStyle(e).backgroundImage; e.style.backgroundImage = ''; }
 e.remove(); return out; })()

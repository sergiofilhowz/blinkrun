(async () => {
  // Pictures that styles give as contents have their size: at once, when they come, and never when they fail.
  const out = {}, box = document.body.appendChild(document.createElement('div')); box.style.cssText = 'font: 16px/20px monospace; width: 300px';
  const svg = (w, h, more = '') => `url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' ${w ? `width='${w}'` : ''} ${h ? `height='${h}'` : ''} ${more}/>`)}")`;
  const size = (e) => { const r = e.getBoundingClientRect(); return `${+r.width.toFixed(2)}x${+r.height.toFixed(2)}`; };
  const seen = (css, html = '<b class=t></b>') => { box.innerHTML = `<style>${css}</style>${html}`; return size(box.querySelector('.t')); };
  const loads = (src) => new Promise((r) => { const i = new Image(); i.onload = i.onerror = r; i.src = src; }), turn = () => new Promise((r) => requestAnimationFrame(() => setTimeout(r)));
  out.before = seen(`.t::before { content: ${svg(30, 12)} }`); out.after = seen(`.t::after { content: "a" ${svg(30, 12)} "b" }`); out.block = seen(`.t { display: inline-block } .t::before { display: block; content: ${svg(30, 50)} }`);
  out.itself = seen(`.t { content: ${svg(33, 44)}; display: inline-block }`, '<b class=t>text</b>'); out.sized = seen(`.t { content: ${svg(33, 44)}; display: block; width: 66px }`, '<b class=t>text</b>'); out.ratio_only = seen(`.t { display: inline-block } .t::before { content: ${svg(0, 0, "viewBox='0 0 2 1'")} }`);
  out.set = seen(`.t { display: inline-block } .t::before { content: image-set(${svg(30, 12)} 2x) }`); out.image_of_img = seen(`.t { content: ${svg(21, 22)} }`, '<img class=t>');
  const came = async (key, css, html, path) => { const first = seen(css, html); await loads(path); await turn(); out[key] = `${first} ${size(box.querySelector('.t'))}`; };
  await came('late', '.t { display: inline-block } .t::before { content: url("/card.png?content") }', undefined, '/card.png?content'); await came('missing', '.t { display: inline-block } .t::before { content: "a" url("/none.png") }', undefined, '/none.png');
  await came('item', 'ul { margin: 0; padding: 0; list-style: inside url("/card.png?item") } li { display: inline-block }', '<ul><li class=t></ul>', '/card.png?item'); await came('item_missing', 'ul { margin: 0; padding: 0; list-style: inside square url("/none2.png") } li { width: max-content }', '<ul><li class=t></ul>', '/none2.png');
  await came('set_of_pixels', '.t { display: inline-block } .t::before { content: image-set(url("/card.png?set") 2x) }', undefined, '/card.png?set');
  out.square_alone = seen('ul { margin: 0; padding: 0; list-style: inside square } li { width: max-content }', '<ul><li class=t></ul>'); out.square_text = seen('ul { margin: 0; padding: 0; list-style: inside square } li { width: max-content }', '<ul><li class=t>x</ul>');
  out.item_data = seen(`ul { margin: 0; padding: 0; list-style: inside ${svg(40, 41)} } li { width: max-content }`, '<ul><li class=t>x</ul>'); out.marker = seen(`ul { margin: 0; padding: 0; list-style-position: inside } li { width: max-content } li::marker { content: ${svg(15, 16)} "m" }`, '<ul><li class=t>x</ul>'); out.outside = seen(`li { list-style-image: ${svg(40, 41)} }`, '<ul><li class=t>x</ul>');
  box.innerHTML = `<style>.t { display: inline-block } .t::before { content: ${svg(10, 10)} } .t.u::before { content: ${svg(20, 10)} }</style><b class=t></b>`; const t = box.querySelector('.t'), steps = [size(t)]; t.className = 't u'; steps.push(size(t)); t.className = 't'; steps.push(size(t)); t.className = ''; steps.push(size(t)); out.changes = steps.join(' ');
  box.remove(); return out;
})()

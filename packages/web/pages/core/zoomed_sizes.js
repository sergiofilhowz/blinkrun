(async () => {
  // The sizes that CSSOM View gives in an element's own px, under zoom: its own, a parent's, an offset parent's.
  const o = {};
  const sizes = (e) => [e.clientWidth, e.clientHeight, e.clientLeft, e.clientTop, e.scrollWidth, e.scrollHeight, e.offsetWidth, e.offsetHeight, e.offsetLeft, e.offsetTop].join() + ' in ' + (e.offsetParent ? e.offsetParent.id || e.offsetParent.localName : null);
  const rect = (e) => { const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height].join(); };
  const box = 'width:200px;height:100px;overflow:auto;border:3px solid;padding:5px;margin:7px';
  for (const z of ['1', '2', '1.5', '0.5', '1.1', '75%']) {
    document.body.innerHTML = `<div style="height:20px"></div><div id=a style="${box};zoom:${z}"><div style="height:500px;width:400px"></div></div>`;
    const a = document.getElementById('a');
    a.scrollTop = 33; a.scrollLeft = 11;
    o['own ' + z] = [sizes(a), rect(a), a.scrollTop, a.scrollLeft, a.currentCSSZoom].join(' | ');
    a.scrollTo(5, 1e6);
    o['far ' + z] = [a.scrollTop, a.scrollLeft].join();
    a.scrollBy(0, -10);
    o['by ' + z] = [a.scrollTop, a.scrollLeft].join();
  }
  for (const [outer, inner] of [['2', '1'], ['2', '1.5'], ['1', '2'], ['0.5', '3']]) {
    document.body.innerHTML = `<div style="height:20px"></div><div id=p style="position:relative;border:4px solid;padding:6px;zoom:${outer}"><div id=m style="height:30px;margin-left:9px"><div id=c style="${box};zoom:${inner}">text</div></div><span id=s style="zoom:${inner}">inline</span></div>`;
    for (const id of ['p', 'm', 'c', 's']) o[`${outer} ${inner} ${id}`] = sizes(document.getElementById(id));
  }
  document.body.innerHTML = `<div id=r style="${box};zoom:1.5"><b id=i>word</b></div><img id=g width=40 height=30 style="zoom:2;border:1px solid"><svg id=v width=50 height=20 style="zoom:2"></svg><input id=f value="much more text than there is room for" style="zoom:2;width:80px">`;
  const r = document.getElementById('r'), g = document.getElementById('g');
  o.observed = await new Promise((done) => new ResizeObserver(([e], w) => { w.disconnect(); const b = (l) => [l[0].inlineSize, l[0].blockSize].join(); done([e.contentRect.x, e.contentRect.y, e.contentRect.width, e.contentRect.height, b(e.contentBoxSize), b(e.borderBoxSize), b(e.devicePixelContentBoxSize)].join(' ')); }).observe(r));
  o.crossed = await new Promise((done) => new IntersectionObserver(([e], w) => { w.disconnect(); done([e.boundingClientRect.width, e.intersectionRect.height].join()); }).observe(r));
  r.addEventListener('mousedown', (e) => { o.pointed = [e.offsetX, e.offsetY, e.layerX, e.layerY, e.pageX, e.x].join(); });
  r.dispatchEvent(new MouseEvent('mousedown', { clientX: 60, clientY: 50 }));
  o.image = [g.width, g.height, g.x, g.y, sizes(g)].join();
  o.svg = [document.getElementById('v').clientWidth, document.getElementById('v').clientHeight].join();
  const f = document.getElementById('f');
  f.scrollLeft = 12;
  o.field = [f.clientWidth, f.scrollWidth, f.scrollLeft].join();
  for (const z of ['0.75', '1.5', '1.1', '0.3']) {
    document.body.innerHTML = [400, 401, 402, 403, 404, 405].map((w) => `<div class=f style="width:50px;height:20px;overflow:auto;zoom:${z}"><div style="width:${w}px;height:${w}px"></div></div>`).join('');
    o['parts ' + z] = [...document.querySelectorAll('.f')].map((e) => [e.scrollWidth, e.scrollHeight, e.clientWidth, e.offsetWidth].join()).join(' ');
  }
  document.body.innerHTML = '';
  document.documentElement.style.zoom = '2';
  document.body.innerHTML = `<div id=a style="${box}">text</div>`;
  for (const [n, e] of [['html', document.documentElement], ['body', document.body], ['a', document.getElementById('a')]]) o['page ' + n] = sizes(e);
  document.documentElement.style.zoom = '';
  return o;
})()

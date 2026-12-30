(async () => {
  const out = {};
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  {
    const div = document.createElement('div'); div.append('a', '');
    const r = document.createRange(); r.setStartBefore(div.lastChild); r.setEnd(div.lastChild, 0);
    div.normalize(); out.normalize = [r.startContainer.nodeName, r.startOffset, r.endContainer.nodeName, r.endOffset, div.childNodes.length];
    const e = document.createElement('div'); e.append('', 'b', '', 'c', ''); const q = document.createRange(); q.setStart(e.firstChild, 0); q.setEnd(e.lastChild, 0);
    const s = document.createRange(); s.setStart(e.childNodes[2], 0); s.setEnd(e.childNodes[3], 1);
    const u = document.createRange(); u.setStart(e, 3); u.setEnd(e, 5);
    e.normalize(); out.more = [q, s, u].map((x) => [x.startContainer.nodeName, x.startOffset, x.endContainer.nodeName, x.endOffset]);
  }
  {
    document.body.innerHTML = '<style>#w{position:absolute;left:0;top:0;width:100px;height:100px} #w::after{content:"";position:absolute;left:0;top:0;width:100px;height:100px;z-index:2} #b{position:absolute;left:0;top:0;width:100px;height:100px;z-index:1}</style><div id=w></div><div id=b><span style="display:block;height:50px">x<b>y</b>z</span></div>';
    out.points = document.elementsFromPoint(5, 5).map((e) => e.id || e.tagName);
  }
  for (const [name, make] of Object.entries({
    svgHref: () => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'script'); s.setAttribute('href', 'data:text/javascript,ran.push(1)'); return s; },
    svgXlink: () => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'script'); s.setAttributeNS('http://www.w3.org/1999/xlink', 'href', 'data:text/javascript,ran.push(1)'); return s; },
    svgXlinkPrefix: () => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'script'); s.setAttributeNS('http://www.w3.org/1999/xlink', 'xlink:href', 'data:text/javascript,ran.push(1)'); return s; },
    svgText: () => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'script'); s.textContent = 'ran.push(1)'; return s; },
  })) {
    globalThis.ran = [];
    const svg = document.body.appendChild(document.createElementNS('http://www.w3.org/2000/svg', 'svg'));
    const s = make(); let loads = 0; s.addEventListener('load', () => loads++);
    svg.append(s); await wait(50); out[name] = [ran.length, loads];
  }
  {
    const frame = document.createElement('iframe'); let loads = 0; frame.onload = () => loads++;
    frame.srcdoc = 'x'; document.body.append(frame); await wait(50);
    const d = frame.contentDocument; const div = d.createElement('div'); div.attachShadow({ mode: 'open' }).innerHTML = '<meta http-equiv=refresh content="0; url=about:blank">';
    d.body.append(div); await wait(100); out.refreshShadow = loads;
    d.body.insertAdjacentHTML('beforeend', '<meta http-equiv=refresh content="0; url=about:blank">'); await wait(200); out.refresh = loads;
  }
  return out;
})()

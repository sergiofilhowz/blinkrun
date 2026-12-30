(async () => {
  const out = {};
  document.head.insertAdjacentHTML('beforeend', '<style>body{margin:0;font:20px/30px monospace} #a::first-letter,#c::first-letter,#d::first-letter{font-size:40px} #b::first-letter{color:red} p,pre{margin:0;height:60px;font:inherit} #f::first-letter{float:left;font-size:60px} #g::first-letter{color:red} #h::first-letter{text-transform:uppercase} #i::first-letter{color:red} #i{width:60px}</style>');
  document.body.innerHTML = '<p id=a contenteditable>hello world</p><p id=b>hello world</p><p id=c>  hello world</p><pre id=d>"h\u00e9llo\nworld</pre><p id=e>plain</p><p id=f>hello world</p><p id=g>h</p><p id=h>hello <b>bold</b> world</p><p id=j>hello <b>bold</b> world</p><p id=i>hello world wide</p>';
  const s = getSelection();
  for (const id of ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j']) {
    const node = document.getElementById(id).firstChild; const r = document.createRange();
    out[id] = []; out[id + 'say'] = []; out[id + 'wide'] = [];
    for (let i = 0; i <= Math.min(8, node.length); i++) {
      r.setStart(node, i); r.collapse(true); const b = r.getBoundingClientRect(); out[id].push([i, Math.round(b.left * 10) / 10, Math.round(b.height)]);
      r.setEnd(node, node.length); out[id + 'wide'].push(Array.from(r.getClientRects(), (q) => [q.left, q.width].map(Math.round)));
      s.removeAllRanges(); s.addRange(r.cloneRange()); out[id + 'say'].push(s.toString());
      r.setStart(node, 0); r.setEnd(node, i); s.removeAllRanges(); s.addRange(r.cloneRange()); out[id + 'say'].push(s.toString());
    }
    out[id + 'in'] = document.getElementById(id).innerText;
    const top = document.getElementById(id).getBoundingClientRect().top;
    for (const y of [10, 20]) out[id + 'pt' + y] = [5, 15, 20, 26, 30, 40, 50, 60, 70, 90].map((x) => { const c = document.caretRangeFromPoint(x, top + y); return c && [c.startContainer.nodeName, c.startOffset]; });
  }
  const n = document.getElementById('a').firstChild; s.collapse(n, 0); out.move = [];
  for (let i = 0; i < 5; i++) { s.modify('move', 'forward', 'character'); out.move.push(s.focusOffset); }
  s.collapse(n, 4); for (let i = 0; i < 5; i++) { s.modify('move', 'backward', 'character'); out.move.push(s.focusOffset); }
  s.collapse(n, 0); s.modify('move', 'forward', 'word'); out.word = s.focusOffset; s.modify('move', 'backward', 'word'); out.back = s.focusOffset;
  s.collapse(n, 3); s.modify('move', 'forward', 'lineboundary'); out.end = s.focusOffset;
  for (const id of ['f', 'g', 'h', 'i']) { const e = document.getElementById(id); s.selectAllChildren(e); out[id + 'all'] = [s.toString(), Array.from(s.getRangeAt(0).getClientRects(), (q) => [q.left, q.width, q.height].map(Math.round))]; }
  s.collapse(document.getElementById('i').firstChild, 0); out.lines = []; for (let i = 0; i < 3; i++) { s.modify('move', 'forward', 'line'); out.lines.push(s.focusOffset); } for (let i = 0; i < 3; i++) { s.modify('move', 'backward', 'line'); out.lines.push(s.focusOffset); }
  return out;
})()

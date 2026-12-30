(async () => {
  const out = {};
  document.body.innerHTML = `<style>body{margin:0}#s{width:200px;height:100px;overflow:scroll;padding:10px 20px 30px 40px;border:5px solid;position:relative}#s::-webkit-scrollbar{width:0;height:0}#t{position:sticky;width:20px;height:20px}#big{height:1000px;width:1000px}#before{height:300px}</style><div id=s><div id=before></div><div id=t></div><div id=big></div></div>`;
  const cs = getComputedStyle(t), at = () => { const a = t.getBoundingClientRect(), b = s.getBoundingClientRect(); return `${a.x - b.x},${a.y - b.y}`; };
  for (const css of ['top:10%', 'bottom:10%', 'top:calc(10% + 1px)', 'left:10%', 'right:10%', 'top:5px;bottom:5px', 'top:50%;left:50%', 'inset:auto']) {
    t.style.cssText = css; const row = [];
    for (const [x, y] of [[0, 0], [0, 290], [0, 600], [300, 300]]) { s.scrollTo(x, y); row.push(at()); }
    out[css] = `${cs.top} ${cs.right} ${cs.bottom} ${cs.left} | ${row.join(' ')}`;
  }
  document.body.innerHTML = '<style>body{margin:0}#t{position:sticky;top:10%;left:5%;height:20px}</style><div id=t>x</div><div style="height:3000px"></div>';
  out.window = [getComputedStyle(t).top, getComputedStyle(t).left, getComputedStyle(t).bottom].join(' ');
  document.body.innerHTML = '<style>p::first-letter{color:red;font-size:40px;margin-left:3px;float:left}p{font-size:10px;line-height:20px;width:200px}q::before{content:"abc";position:relative;left:10%}</style><p id=p>Hello</p><p><q id=q>x</q></p>';
  const f = getComputedStyle(p, '::first-letter'); out.letter = [f.color, f.fontSize, f.marginLeft, f.float, f.display].join(' ');
  return out;
})()

// Handlers written as attributes: what their names mean, and what their text is.
(() => {
  const out = {}, r = [], say = f => { try { return String(f()) } catch (e) { return e.name + ': ' + e.message } }
  window.r = r; window.e = 5
  document.body.innerHTML = `<form id=fo><input name=q value=7><button type=button id=o onclick="r.push(String(d), String(f), typeof e, q.value, this === event.target, arguments.length); d.hidden = false">open</button></form>
    <div id=d hidden>x</div><p id=f>y</p><b id=x onclick="return typeof e">x</b><b id=y onclick="'use strict'; return this === undefined">y</b>
    <svg onclick="1"><rect onclick="2" onload="3"/></svg><i onerror="4" onclick="// a comment"></i><math onclick="5"></math>`
  o.click()
  out.names = [...r, d.hidden, x.onclick(), y.onclick(), (0, y.onclick)()]
  for (const s of ['#o', 'svg', 'rect', 'i', 'math']) for (const n of ['onclick', 'onerror', 'onload']) {
    const it = document.querySelector(s)[n]; if (it) out[s + ' ' + n] = [String(it), it.name, it.length]
  }
  for (const n of ['onerror', 'onload', 'onmessage', 'onbeforeunload']) {
    document.body.setAttribute(n, 'return [...arguments].join()')
    out['body ' + n] = [String(document.body[n]), window[n] === document.body[n], window[n].length, say(() => window[n](1, 2))]
    document.body.removeAttribute(n); out['body ' + n].push(String(window[n]))
  }
  return out
})()

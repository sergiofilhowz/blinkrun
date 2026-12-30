// The same in selectors and other properties.
(() => {
  const out = {};
  const e = document.createElement('div'); e.id = 'a\uFFFD'; e.className = 'b\uFFFD \uFFFD'; document.body.append(e);
  for (const s of ['#a\\', '.b\\', '.\\', '[id="a\\', '[id=a\\', '[id="a\\\uFFFD"]', '\\', '#\\', ':is(.b\\', '#a\\\n', '#a\\ ']) { try { out[s] = document.querySelectorAll(s).length; } catch (x) { out[s] = x.name; } }
  for (const [p, v] of [['animation-name', 'a\\'], ['animation-name', '\\'], ['background-image', 'url(a\\'], ['font-family', '"a\\'], ['width', '1\\'], ['width', '1p\\'], ['content', '"\\'], ['color', 'red\\'], ['color', 're\\64'], ['color', 're\\64 ']]) { e.style.cssText = ''; e.style.setProperty(p, v); out[p + ' ' + v] = e.style.cssText; }
  e.remove();
  return out;
})()

// The end of the text closes brackets.
(() => {
  const out = {};
  const e = document.createElement('div'); e.id = 'a'; e.className = 'b'; e.innerHTML = '<p lang=en></p><p></p>'; document.body.append(e);
  const all = ['[id=a', '[id="a"', '[id="a', '[id', '[', '[id=', '[id=a i', ':is(.b', ':is(', ':not(.b', ':where(.b, #a', ':nth-child(2', ':nth-child(2 of p', ':nth-child(', ':lang(en', ':lang(', ':has(p', ':has(> p:not(.x', ':dir(ltr', '#a:is(.b:is(div', '::slotted(p', '::part(a', ':host(p', ':state(a', '::highlight(a', '(', ':is(.b)', '[id=a]x', ':is(.b))', ':is(.b]', ':heading(1'];
  for (const s of all) { try { out[s] = document.querySelectorAll(s).length; } catch (x) { out[s] = x.name; } }
  const sheet = new CSSStyleSheet();
  for (const s of all) { try { sheet.replaceSync('a{}'); sheet.cssRules[0].selectorText = s; out['rule ' + s] = sheet.cssRules[0].selectorText; } catch (x) { out['rule ' + s] = x.name; } }
  for (const s of all.filter(s => !s.startsWith('[') && s !== ':is(' && s !== ':is(.b]')) { out['supports ' + s] = CSS.supports('selector(' + s) + ' ' + CSS.supports('selector(' + s + ')'); }
  e.remove();
  return out;
})()

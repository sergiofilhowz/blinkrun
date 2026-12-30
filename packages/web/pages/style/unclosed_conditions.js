// The same in conditions, sheets and queries.
(() => {
  const out = {};
  for (const c of ['(display:flex', 'display:flex', '((display:flex', 'not (display:flex', '(display:flex) and (color:red', 'selector(a', 'selector(a:is(b', 'font-tech(variations', 'font-format(woff2', '(width:calc(1px', '(--x:1', '(--x:(', '(display', '(', 'not (', '(display:flex) and', '(display:flex) and (', 'foo(', 'foo(a', '(foo', 'selector(', '(content:"a', '(background:url(a', 'at-rule(@media', '(display:flex))', '((display:flex)', '(not (display:none', 'selector(a) and (display:flex'])
    { let r; try { r = CSS.supports(c); } catch (e) { r = e.name; } out['supports ' + c] = String(r); }
  for (const m of ['(min-width:1px', '(min-width:1px) and (max-width:9999px', '((min-width:1px', 'not (min-width:1px', '(color', '(1px<width', '(1px<width<9999px', 'screen and (color', '(', '(foo', 'foo(', '(min-width:calc(1px', 'print, (color', '((min-width:1px))', '((color) or (hover))', '(((color)))', 'not ((color))', '((color) and ((hover)))', '((color)) and (hover)', '((color) or (hover', '(min-width'])
    { const q = matchMedia(m); out['media ' + m] = q.matches + ' ' + q.media; }
  const box = document.createElement('div'); document.body.append(box);
  const kinds = { container: 'container-type:inline-size;container-name:c;--v:1' };
  let n = 0;
  for (const q of ['(min-width:1px', 'c (min-width:1px', 'style(--v:1', 'style(--v', 'style((--v:1', 'style(--v:1) and (min-width:1px', 'not style(--v:2', '(min-width']) {
    n++;
    box.innerHTML = `<style>#z${n}{width:7px} @container ${q}`;
    const sheet = box.querySelector('style').sheet;
    out['container ' + q] = [...sheet.cssRules].map(r => r.constructor.name + ':' + (r.conditionText ?? '')).join();
  }
  for (const s of ['@media (color', '@supports (display:flex', '@scope (.a', '@scope (.a) to (.b', '@import url(a', '@import "x', '@layer a', '@media (color){a{b:c', '@supports (display:flex){a{color:red', '@container (width>1px){a{color:red', '@scope (.a){a{color:red', '@font-face{font-family:"a', 'a{color:red', 'a{color:rgb(1,2,3', 'a:is(b', '@media (color){@supports (color:red', '@keyframes x{from{color:red', '@property --q{syntax:"*";inherits:false']) {
    box.innerHTML = '';
    const style = document.createElement('style'); style.textContent = s; box.append(style);
    out['sheet ' + s] = [...style.sheet.cssRules].map(r => r.cssText.replace(/\s+/g, ' ')).join(' | ');
  }
  box.remove();
  return out;
})()

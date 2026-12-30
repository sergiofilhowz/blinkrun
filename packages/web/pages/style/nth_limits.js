// Numbers of `:nth-child()` that are too large.
(() => {
  const out = {};
  const root = document.createElement('div');
  root.innerHTML = '<p></p><p></p><p></p><p></p><p></p>';
  document.body.append(root);
  const sheet = new CSSStyleSheet();
  for (const s of ['n - 2147483648', 'n-2147483648', 'n + 2147483647', '-n + 2147483648', '-n - 2147483648', '-2147483648n', '-2147483648n + 3', '2147483648n+1', 'n - 99999999999999', 'n + 99999999999999', '99999999999999n + 2', '-99999999999999n - 99999999999999', '-1n - 2147483648', '2147483647n - 2147483648', '2147483647n + 2147483647', '-2147483648', '2147483648', '-n+3', '-0n+2', '+n+1', '-1n+0', 'n - 2147483640', 'n - 2147483643', 'n - 2147483645', 'n-2147483640', 'n-99999999999', '3n - 2147483646', '-n+2147483646', '2147483647n + 3', '-2147483648n + 5', 'n-0012']) {
    for (const p of ['nth-child', 'nth-last-child', 'nth-of-type']) {
      try {
        const found = [...root.querySelectorAll(`:${p}(${s})`)].map(e => [...root.children].indexOf(e)).join('');
        sheet.replaceSync(`:${p}(${s}){}`);
        out[`${p} ${s}`] = found + ' ' + sheet.cssRules[0].selectorText;
      } catch (e) { out[`${p} ${s}`] = e.name; }
    }
  }
  root.remove();
  return out;
})()

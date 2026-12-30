// A backslash at the end of a value.
(() => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  for (const v of ['\\', 'a\\', 'a\\\\', 'a \\', '"a\\', 'url(a\\', '(a\\', ' \\ ', 'a\\ ', '\\\\\\', "'\\", '#\\', '@\\', '1\\', 'a/**/\\', '\\\n', 'a\\\n', 'a\\\nb', '"\\\n']) {
    e.style.cssText = ''; e.style.setProperty('--x', v);
    out['set ' + JSON.stringify(v)] = JSON.stringify(e.style.getPropertyValue('--x')) + ' ' + JSON.stringify(getComputedStyle(e).getPropertyValue('--x'));
    e.style.cssText = '--x:' + v;
    out['text ' + JSON.stringify(v)] = JSON.stringify(e.style.getPropertyValue('--x'));
  }
  e.remove();
  return out;
})()

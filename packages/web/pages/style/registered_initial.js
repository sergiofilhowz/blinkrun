// Initial values, and what a custom property may hold.
(() => {
  const out = {};
  const tryIt = (name, f) => { try { out[name] = String(f()); } catch (e) { out[name] = e.name + ': ' + e.message; } };
  let n = 0;
  const reg = (syntax, initialValue) => () => { const name = '--h' + ++n; CSS.registerProperty({ name, syntax, inherits: false, initialValue }); return getComputedStyle(document.body).getPropertyValue(name); };
  for (const v of ['10vw', '10cqw', '1rem', '1rlh', '1lh', 'calc(1vh + 1px)', 'calc(10px * sign(1vw - 1px))', '1svh', 'calc(1px + 0em)', '1ic', '1dvb']) tryIt('length ' + v, reg('<length>', v));
  for (const v of ['light-dark(red, blue)', 'canvastext', 'currentcolor', 'color-mix(in srgb, currentcolor, red)', 'linktext', 'buttonface']) tryIt('color ' + v, reg('<color>', v));
  for (const v of ['url(a)', 'linear-gradient(red, 1em, blue)', 'linear-gradient(red, currentcolor)', 'linear-gradient(red, 1vw, blue)']) tryIt('image ' + v, reg('<image>', v));
  for (const v of ['translate(1em)', 'translate(1vw)', 'none']) tryIt('list ' + v, reg('<transform-list>', v));
  for (const v of ['1em', '"\n', 'a "\n', ' x ', '/**/ x /**/ y /**/']) tryIt('any ' + JSON.stringify(v), reg('*', v));
  for (const [a, b] of [['--', '1'], ['--x', ''], ['--x', ' '], ['--x', '1'], ['--x', ')'], ['--x', 'a;b'], ['--x', '!'], ['--x', 'var(--)'], ['--x', 'var(--a'], ['--x', 'initial'], ['--X', '1']]) tryIt(`supports ${a}:${b}`, () => CSS.supports(a, b));
  for (const c of ['(--x:)', '(--x: )', '(--x:1)', '(--:1)', '(--x:a!important)', '(--x:a;b)', '(--x:{a:b})', '(--x:"a)")']) tryIt('condition ' + c, () => CSS.supports(c));
  const e = document.createElement('div'); document.body.append(e);
  const set = (name, value) => { e.style.cssText = ''; e.style.setProperty(name, value); out[`set ${name} ${JSON.stringify(value)}`] = JSON.stringify(e.style.cssText) + ' ' + JSON.stringify(e.style.getPropertyValue(name)); };
  for (const v of ['', ' ', '1', ' 1 ', '/**/1/**/', 'a)', 'a;b', 'a!b', '!important', '"x', '"\n', 'url(x y)', 'url(x', '(a', '{a;b}', 'initial', 'INITIAL', 'initial x', 'var(--y', 'var(y)', 'env(x)', 'attr(x)', '-->', '<!--', '\\', 'a\\']) set('--x', v);
  set('--', '1'); set('--a b', '1'); set('--é', '1'); set('--1', '1');
  e.remove();
  return out;
})()

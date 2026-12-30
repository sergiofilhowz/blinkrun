// Which names count for a cycle.
(() => {
  const out = {};
  const root = document.createElement('div'); document.body.append(root);
  let n = 0;
  for (const t of [
    '--a:var(--nothing) var(--b);--b:var(--a,1)',
    '--a:var(--nothing) var(--n, var(--b));--b:var(--a,1)',
    '--a:var(--a) var(--b);--b:var(--a,1)',
    '--a:var(--a) var(--n, var(--b));--b:var(--a,1)',
    '--a:var(--n, var(--b)) var(--a);--b:var(--a,1)',
    '--e:2;--a:var(--a) var(--e, var(--b));--b:var(--a,1)',
    '--e:2;--a:var(--nothing) var(--e, var(--b));--b:var(--a,1)',
    '--a:var(--nothing, var(--nothing)) var(--b);--b:var(--a,1)',
    '--a:var(--c) var(--b);--c:var(--a);--b:var(--a,1)',
    '--a:var(--c, var(--b));--c:var(--a);--b:var(--a,1)',
    '--a:var(--c, var(--b));--c:var(--c);--b:var(--a,1)',
    '--c:var(--c);--a:var(--c, var(--b));--b:var(--a,1)',
    '--c:var(--c);--a:var(--c) var(--b);--b:var(--a,1)',
    '--b:var(--a,1);--a:var(--nothing) var(--b)',
    '--b:var(--a,1);--a:var(--a) var(--n, var(--b))',
    '--b:var(--a,1);--a:var(--b) var(--n, var(--c));--c:var(--a,2)',
    '--b:var(--a,1);--a:var(--b, var(--c));--c:var(--a,2)',
    '--a:attr(x) var(--b);--b:var(--a,1)',
    '--a:env(nothing) var(--b);--b:var(--a,1)',
    '--a:env(nothing, var(--b));--b:var(--a,1)',
  ]) {
    root.innerHTML = `<div style="${t}"></div>`;
    const s = getComputedStyle(root.firstChild);
    out[`${n++} ${t}`] = ['--a', '--b', '--c'].map(x => JSON.stringify(s.getPropertyValue(x))).join(' ');
  }
  root.remove();
  return out;
})()

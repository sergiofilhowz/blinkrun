// Pieces that would run together.
(() => {
  const out = {};
  const root = document.createElement('div');
  document.body.append(root);
  let n = 0;
  const ask = (parent, child, ...names) => {
    n++;
    root.innerHTML = `<style>#p${n}{${parent}} #c${n}{${child}}</style><div id=p${n}><div id=c${n}></div></div>`;
    const s = getComputedStyle(root.querySelector(`#c${n}`));
    out[`${n} ${parent} | ${child}`] = names.map(x => '[' + s.getPropertyValue(x) + ']').join(' ; ');
  };
  ask('', '--b:x var(--none, 6);--c:var(--none, 6) x;--d:x var(--none,6);--e:var(--none ,  6  ) x', '--b', '--c', '--d', '--e');
  ask('', '--b:x env(none, 6);--c:env(none, 6) x;--d:x env(none,6);--e:env(none ,  6  ) x;--f:env(none, 6 )', '--b', '--c', '--d', '--e', '--f');
  ask('--a: 5 ', '--b:x  var(--a)  y;--c:x/**/var(--a)/**/y;--d:var(--a) ;--e:(var(--a))', '--b', '--c', '--d', '--e');
  ask('--a:;--b: x', '--c:var(--a)var(--b);--d:var(--a) var(--b);--e:var(--b) var(--a);--f:a var(--a) b', '--c', '--d', '--e', '--f');
  ask('--a:a5;--b:5', '--c:var(--a)%;--d:var(--b)%;--e:var(--b)/**/%;--f:var(--b)var(--b)', '--c', '--d', '--e', '--f');
  ask('--a:-;--b:5;--c:.', '--d:var(--a)var(--b);--e:var(--c)var(--b);--f:var(--b)var(--a);--g:var(--b)var(--c)var(--b);--h:+var(--b)', '--d', '--e', '--f', '--g', '--h');
  ask('--a:/;--b:*;--c:"x"', '--d:var(--a)var(--b);--e:var(--c)var(--c);--f:#var(--c);--g:@var(--c);--h:var(--a)*', '--d', '--e', '--f', '--g', '--h');
  ask('--a:x;--b:(1)', '--d:var(--a)(1);--e:var(--a)var(--b);--f:var(--a)[1];--g:var(--a):var(--b)', '--d', '--e', '--f', '--g');
  ask('--a:1px;--b:-1', '--d:var(--a)-1;--e:var(--a)var(--b);--f:var(--b)var(--b);--g:5var(--b)', '--d', '--e', '--f', '--g');
  ask('--a:u;--b:+1', '--d:var(--a)var(--b);--e:var(--b)var(--a);--f:var(--b)var(--b)', '--d', '--e', '--f');
  root.remove();
  return out;
})()

// Custom properties that name each other, and wide keywords in them.
(() => {
  const out = {};
  const root = document.createElement('div');
  document.body.append(root);
  let n = 0;
  // Each: rules of the parent, rules of the child, names to read
  const ask = (parent, child, ...names) => {
    n++;
    root.innerHTML = `<style>#p${n}{${parent}} #c${n}{${child}}</style><div id=p${n}><div id=c${n}></div></div>`;
    const s = getComputedStyle(root.querySelector(`#c${n}`));
    out[`${n} ${parent} | ${child}`] = names.map(x => s.getPropertyValue(x)).join(' ; ');
  };
  ask('--a:1', '--a:var(--b,var(--a));--b:2', '--a', '--b');
  ask('--a:1', '--a:var(--b);--b:var(--c);--c:var(--a)', '--a', '--b', '--c');
  ask('--a:1', '--a:var(--b);--b:var(--c) var(--a);--c:var(--b)', '--a', '--b', '--c');
  ask('--a:1', '--a:var(--a) var(--b);--b:2', '--a', '--b');
  ask('--a:1', '--a:var(--b,x);--b:var(--b,y);--c:var(--a,z)', '--a', '--b', '--c');
  ask('--a:1', '--a:var(--b,x);--b:var(--c,y);--c:var(--b,z)', '--a', '--b', '--c');
  ask('--a:1;--b:5', '--a:var(--none)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--b, var(--none))', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, var(--none2))', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, initial)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, inherit)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, unset)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, revert)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, revert-layer)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--none, inherit x)', '--a', '--b');
  ask('--a:1;--b:5', '--a:var(--b,);--c:var(--none,)', '--a', '--b', '--c');
  ask('--a:1;--b:5', '--a: ;--c:var(--a)', '--a', '--b', '--c');
  ask('--a:1;--b:5', '--a:;--c:x var(--a) y', '--a', '--b', '--c');
  ask('--a:1;--b:5', '--b:initial;--c:var(--b,7)', '--a', '--b', '--c');
  ask('--a:1;--b:5', '--a:var(--b) var(--b);--b:var(--none, 6)', '--a', '--b');
  ask('--x:red', 'color:var(--x);--x:var(--y);--y:var(--x)', 'color', '--x');
  ask('--x:red;color:blue', 'color:var(--x, green);--x:var(--y);--y:var(--x)', 'color', '--x');
  ask('--x:red;color:blue', 'color:var(--none, inherit)', 'color', '--x');
  ask('--x:red;color:blue', 'color:var(--none, initial)', 'color', '--x');
  ask('--x:red;color:blue', 'color:var(--none, revert)', 'color', '--x');
  ask('--x:red;color:blue', 'color:var(--none)', 'color', '--x');
  ask('--x:inherit;color:blue', 'color:var(--x)', 'color', '--x');
  ask('--A:1;--a:2', '--b:var(--A) var(--a)', '--b', '--A');
  ask('--a:1', '--b:var( --a );--c:var(--a ,x)', '--b', '--c');
  ask('--a:1', '--b:var(--a x);--c:var()', '--b', '--c');
  ask('--a:1', '--b:{ var(--a) };--c:[var(--a)];--d:f(var(--a))', '--b', '--c', '--d');
  ask('--a:1', '--b:a) ;--c:2', '--b', '--c');
  ask('--a:1', '--b:a} ;--c:2', '--b', '--c');
  ask('--a:1', '--b:x!important;--c:x ! important;--d:!x', '--b', '--c', '--d');
  ask('--a:1', '--:5;--b:var(--);--c:var(--,7)', '--', '--b', '--c');
  ask('--a:1', '--b: "x" ;--c:"y;--d:3', '--b', '--c', '--d');
  ask('--a:1', '--b:/* x */ 5 /* y */;--c:5/**/6;--d:a /**/ b', '--b', '--c', '--d');
  ask('--a:5', '--b:var(--a)%;--c:var(--a)px;--d:-var(--a);--e:var(--a)var(--a)', '--b', '--c', '--d', '--e');
  ask('--a:5', 'width:var(--a)%;height:var(--a)px;--d:#var(--a)', 'width', 'height', '--d');
  ask('--a:5', '--b:URL(var(--a));--c:url(x y);--d:url("var(--a)")', '--b', '--c', '--d');
  ask('--a:5', '--b:VAR(--a);--c:Var(--a, 3);--d:env(--a, 4)', '--b', '--c', '--d');
  ask('--a:5', '--a\\;b:1;--c:var(--a\\;b)', '--a\\;b', '--a;b', '--c');
  root.remove();
  return out;
})()

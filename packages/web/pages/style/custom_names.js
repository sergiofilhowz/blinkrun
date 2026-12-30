// Custom properties in the list of a computed style.
(() => {
  const out = {};
  const root = document.createElement('div'); document.body.append(root);
  root.innerHTML = `<style>@property --rz{syntax:"<length>";inherits:false;initial-value:1px}@property --ra{syntax:"<length>";inherits:true;initial-value:1px}@property --rn{syntax:"*";inherits:true}
  #p{--z:1;--a:2;--m:3;--gone:4} #c{--b:5;--a:6;--gone:initial;--empty:;--q:var(--none);--rz:3px}</style><div id=p><div id=c><i></i></div></div>`;
  const names = e => { const s = getComputedStyle(e); const l = []; for (const n of s) if (n.startsWith('--')) l.push(n); return l.sort().join() + ' of ' + (s.length - l.length); };
  out.p = names(root.querySelector('#p')); out.c = names(root.querySelector('#c')); out.i = names(root.querySelector('i')); out.body = names(document.body);
  const s = getComputedStyle(root.querySelector('#c')); out.last = [s[s.length - 1], s.item(s.length - 2)].every(n => n.startsWith('--')) + ' ' + [s[0], s[393], s[394], s[395]].join();
  out.priority = s.getPropertyPriority('--a'); out.text = s.cssText.length > 0;
  root.remove();
  return out;
})()

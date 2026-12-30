// Those that are declared without coming to a value are in the list too.
(() => {
  const out = {};
  const root = document.createElement('div'); document.body.append(root);
  for (const t of ['--new:initial', '--uns:unset', '--inh:inherit', '--rev:revert', '--a:var(--none)', '--a:var(--a)', '--a:var(--none, initial)', '--e:', '--u:1;--u:initial', '--r:zz', '--r:var(--none)', '--r:initial']) {
    root.innerHTML = `<style>@property --r{syntax:"<length>";inherits:true;initial-value:1px}</style><div style="${t}"><p></p></div>`;
    const names = e => { const l = []; for (const n of getComputedStyle(e)) if (n.startsWith('--')) l.push(n); return l.sort().join(); };
    out[t] = names(root.querySelector('div')) + ' / ' + names(root.querySelector('p'));
  }
  root.remove();
  return out;
})()

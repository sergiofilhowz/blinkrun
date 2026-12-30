// The same with `zoom`.
(() => {
  const out = {};
  const root = document.createElement('div'); document.body.append(root);
  let n = 0;
  for (const [reg, parent, child] of [['<number>', 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));zoom:calc(var(--x)/10)'], ['<number>', 'font-size:10px', 'font-size:20px;--x:tan(atan2(1rem, 1px));zoom:calc(var(--x)/16)'], ['<length>', 'font-size:10px', 'font-size:20px;--x:1em;zoom:2'], ['<length>', 'font-size:10px;zoom:2', 'font-size:20px;--x:1em'], ['<length>', 'font-size:10px;zoom:2', 'font-size:2em;--x:1em;width:var(--x)'], ['*', 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));zoom:calc(var(--x)/10)'], ['<number>', 'font-size:10px', 'font-size:20px;zoom:calc(tan(atan2(1em, 1px))/10)'], ['<length>', 'zoom:2;font-size:10px', '--x:10px;width:var(--x)']]) {
    n++;
    root.innerHTML = `<style>@property --x{syntax:"${reg}";inherits:false;${reg === '*' ? '' : 'initial-value:' + (reg === '<number>' ? '1' : '1px')}} #p${n}{${parent}} #c${n}{${child}}</style><div id=p${n}><div id=c${n}></div></div>`;
    const s = getComputedStyle(root.querySelector(`#c${n}`));
    out[`${n} ${reg} ${parent} | ${child}`] = ['--x', 'zoom', 'font-size', 'width'].map(x => s.getPropertyValue(x)).join(' ; ');
  }
  root.remove();
  return out;
})()

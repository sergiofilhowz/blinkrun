// Typed values that count in the font they help to make.
(() => {
  const out = {};
  const root = document.createElement('div');
  document.body.append(root);
  let n = 0;
  const ask = (props, parent, child, ...names) => {
    n++;
    const rules = props.map(p => { const [name, syntax, inherits, initial] = p; return `@property ${name}{syntax:"${syntax}";inherits:${inherits};${initial === undefined ? '' : `initial-value:${initial};`}}`; }).join('');
    root.innerHTML = `<style>${rules}#p${n}{${parent}} #c${n}{${child}}</style><div id=p${n}><div id=c${n}></div></div>`;
    const s = getComputedStyle(root.querySelector(`#c${n}`));
    out[`${n} ${JSON.stringify(props)} ${parent} | ${child}`] = names.map(x => s.getPropertyValue(x)).join(' ; ');
  };
  const L = ['--x', '<length>', false, '1px'], N = ['--x', '<number>', false, '1'];
  ask([L], 'font-size:10px', 'font-size:20px;--x:2em;line-height:var(--x)', '--x', 'line-height');
  ask([L], 'font-size:10px', 'font-size:20px;--x:2em;font-weight:calc(400 + 100 * sign(var(--x)))', '--x', 'font-weight');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));font-weight:calc(100 * var(--x))', '--x', 'font-weight');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));font-size-adjust:var(--x)', '--x', 'font-size-adjust');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));font-family:x, var(--x)', '--x', 'font-family');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));font-feature-settings:"tnum" var(--x)', '--x', 'font-feature-settings');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));opacity:calc(var(--x)/100)', '--x', 'opacity');
  ask([N], 'font-size:10px', 'font-size:20px;--x:tan(atan2(1em, 1px));zoom:calc(var(--x)/10)', '--x', 'zoom');
  ask([L], 'font-size:10px', 'font-size:20px;--x:2em;--y:var(--x);font-variation-settings:"xhgt" calc(100 * sign(var(--y)))', '--x', '--y');
  ask([], 'font-size:10px', 'font-size:20px;font-size-adjust:calc(tan(atan2(1em, 1px)));letter-spacing:1em;word-spacing:1em;text-indent:1em;font-variation-settings:"a123" calc(tan(atan2(1em, 1px)))', 'font-size-adjust', 'letter-spacing', 'word-spacing', 'text-indent', 'font-variation-settings');
  ask([L], 'font-size:10px', 'font-size:20px;--x:2em;letter-spacing:var(--x)', '--x', 'letter-spacing');
  ask([L], 'font-size:10px', 'font:20px/var(--x) serif;--x:2em', '--x', 'line-height');
  ask([L], 'font-size:10px', 'font:var(--x)/2 serif;--x:2em', '--x', 'line-height', 'font-size', 'font-family');
  ask([L], 'font-size:10px', 'font:calc(20px * sign(var(--x))) serif;--x:2vw', '--x', 'font-size');
  ask([['--x', '<length>', false, '10vw']], '', '--y:var(--x)', '--x', '--y');
  ask([['--x', '<color>', false, 'red'], ['--y', '<length>', false, '1px']], 'color:red', 'color:blue;--x:currentcolor;--y:1em;border:var(--y) solid var(--x)', '--x', '--y', 'border-top');
  ask([['--g', '<color>#', false, 'red']], '', '--g:red,lime;background:linear-gradient(var(--g))', '--g', 'background-image');
  root.remove();
  return out;
})()

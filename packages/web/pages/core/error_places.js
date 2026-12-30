(async () => {
  // What `error` events say of the place, and `stack` of the frames, for code without a file.
  const out = {};
  const seen = [];
  const cut = (text) => String(text).replaceAll(file.src, 'FILE').replaceAll(location.href, 'PAGE').replaceAll('\n', ' ~ ');
  const hear = (event) => { seen.push(`${cut(event.message)} | ${cut(event.filename)} | ${event.lineno > 3 ? 'n' : event.lineno}:${event.lineno > 3 ? 'n' : event.colno} | ${event.error && event.error.stack ? cut(event.error.stack.split('\n').slice(0, 2).join('\n')).replace(/:\d\d+:\d+/g, ':n:n') : event.error}`); event.preventDefault(); };
  addEventListener('error', hear);
  const wait = () => new Promise((done) => setTimeout(done, 20));
  // In a file of its own: what the outside evaluates has other names in Chromium.
  const make = () => {
  globalThis.ways = {
    timer: () => setTimeout('nope1()', 1),
    timer_lines: () => setTimeout('\n\n  nope2()', 1),
    timer_syntax: () => setTimeout('let = = 3', 1),
    interval: () => { const id = setInterval(`clearInterval(globalThis.stops); nope3()`, 1); globalThis.stops = id; },
    eval_in_timer: () => setTimeout(() => eval('nope4()'), 1),
    indirect_eval: () => setTimeout(() => (0, eval)('nope5()'), 1),
    named_eval: () => setTimeout(() => (0, eval)('nope6()\n//# sourceURL=named.js'), 1),
    named_timer: () => setTimeout('nope7()\n//# sourceURL=timed.js', 1),
    made: () => setTimeout(new Function('nope8()'), 1),
    handler: () => { const b = document.createElement('b'); b.setAttribute('onclick', 'nope9()'); b.click(); },
    handler_syntax: () => { const b = document.createElement('b'); b.setAttribute('onclick', 'let = = 4'); b.click(); },
    script: () => { const s = document.createElement('script'); s.textContent = 'nope10()'; document.head.append(s); },
    script_syntax: () => { const s = document.createElement('script'); s.textContent = 'let = = 5'; document.head.append(s); },
    named_script: () => { const s = document.createElement('script'); s.textContent = 'nope11()\n//# sourceURL=own.js'; document.head.append(s); },
    blob: () => { const s = document.createElement('script'); s.src = URL.createObjectURL(new Blob(['nope12()'])); document.head.append(s); },
    data: () => { const s = document.createElement('script'); s.src = 'data:text/javascript,nope13()'; document.head.append(s); },
    data_syntax: () => { const s = document.createElement('script'); s.src = 'data:text/javascript,let = = 6'; document.head.append(s); },
    error_of_dom: () => setTimeout(() => document.body.append(document), 1),
    error_like: () => setTimeout(() => { throw { message: 'm', stack: 's', name: 'n' }; }, 1),
    error_without_stack: () => setTimeout(() => { const e = new Error('w'); delete e.stack; Object.defineProperty(e, 'stack', { value: 'mine' }); throw e; }, 1),
    made_before: () => { const e = new RangeError('b'); setTimeout(() => { throw e; }, 1); },
    reported: () => reportError(new Error('r')),
    reported_value: () => reportError(5),
    reported_null: () => reportError(null),
    reported_text: () => reportError('text'),
  };
  };
  const file = document.createElement('script');
  file.src = URL.createObjectURL(new Blob([`(${make})()`]));
  await new Promise((done) => { file.onload = done; document.head.append(file); });
  for (const [name, way] of Object.entries(ways)) {
    seen.length = 0;
    try { way(); } catch (error) { seen.push('threw ' + error.message); }
    await wait();
    out[name] = seen.join(' && ').replace(/blob:\S+?(:\d)/g, 'BLOB$1').replace(/blob:\S+/g, 'BLOB').replace(/:n:n/g, ':n');
  }
  removeEventListener('error', hear);
  return out;
})()

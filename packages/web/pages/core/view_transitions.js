(async () => {
  const out = {};
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  const show = (e) => e instanceof Error || e instanceof DOMException ? `${e.name}: ${e.message}` : String(e);
  document.body.innerHTML = '<div id=a style="width:50px;height:20px;background:red">a</div>';
  const follow = (log, name, t) => {
    t.updateCallbackDone.then((v) => log.push(`${name} updated ${v}`), (e) => log.push(`${name} not updated ${show(e)}`));
    t.ready.then((v) => log.push(`${name} ready ${v}`), (e) => log.push(`${name} not ready ${show(e)}`));
    t.finished.then((v) => log.push(`${name} finished ${v}`), (e) => log.push(`${name} not finished ${show(e)}`));
  };
  {
    const log = [];
    const t = document.startViewTransition(() => { log.push('callback ' + (document.activeViewTransition === t)); a.textContent = 'b'; });
    follow(log, 't', t);
    log.push('sync');
    Promise.resolve().then(() => log.push('micro'));
    requestAnimationFrame(() => { log.push('frame'); requestAnimationFrame(() => log.push('second frame')); });
    await t.ready;
    out.pseudo = document.getAnimations().map((one) => `${one.effect.pseudoElement} ${one.animationName} ${one.effect.getTiming().duration}`).sort();
    out.active = [document.activeViewTransition === t, document.elementFromPoint(20, 20)?.tagName, getComputedStyle(document.documentElement).viewTransitionName];
    const before = performance.now();
    await t.finished;
    out.lasted = Math.floor((performance.now() - before) / 100);
    await wait(30);
    out.plain = log;
    out.after = [String(document.activeViewTransition), document.elementFromPoint(20, 20)?.id, document.getAnimations().length];
  }
  {
    const log = [];
    const t = document.startViewTransition(async () => { log.push('callback'); await wait(50); log.push('callback over'); return 5; });
    follow(log, 't', t);
    await t.updateCallbackDone;
    t.skipTransition();
    log.push('skipped');
    await wait(30);
    out.skipped = log;
  }
  {
    const log = [];
    const t = document.startViewTransition(() => { log.push('callback'); });
    follow(log, 't', t);
    t.skipTransition();
    log.push('sync');
    await wait(100);
    out.skippedEarly = log;
  }
  {
    const log = [];
    const one = document.startViewTransition(() => { log.push('callback 1'); });
    follow(log, 'one', one);
    const two = document.startViewTransition(() => { log.push('callback 2'); });
    follow(log, 'two', two);
    log.push('sync');
    await two.finished;
    await wait(30);
    out.twice = log;
  }
  {
    const log = [];
    const t = document.startViewTransition(() => { log.push('callback'); throw new TypeError('no'); });
    follow(log, 't', t);
    await wait(100);
    out.throws = log;
  }
  {
    const log = [];
    const t = document.startViewTransition(() => Promise.reject(new RangeError('later')));
    follow(log, 't', t);
    await wait(100);
    out.rejects = log;
  }
  {
    const log = [];
    const t = document.startViewTransition();
    follow(log, 't', t);
    await wait(100);
    t.skipTransition();
    await wait(30);
    out.empty = log;
  }
  {
    const log = [];
    const t = document.startViewTransition({ update: () => { log.push('update'); }, types: ['slide', 'left'] });
    follow(log, 't', t);
    out.types = [[...t.types], t.types.size, t.types.has('left'), String(t.types), t.types === t.types];
    t.types.add('more');
    await t.ready;
    t.skipTransition();
    await wait(30);
    out.typesLog = log;
  }
  {
    const style = document.head.appendChild(document.createElement('style'));
    style.textContent = '::view-transition-group(*), ::view-transition-old(*), ::view-transition-new(*) { animation-duration: 20ms }';
    const t = document.startViewTransition(() => {});
    await t.ready;
    const before = performance.now();
    await t.finished;
    out.short = performance.now() - before < 150;
    style.textContent = ':root { view-transition-name: none } #a { view-transition-name: box }';
    const s = document.startViewTransition(() => { a.style.width = '100px'; });
    await s.ready;
    out.named = document.getAnimations().map((one) => `${one.effect.pseudoElement} ${one.animationName}`).sort();
    s.skipTransition();
    await s.finished;
    a.insertAdjacentHTML('afterend', '<p style="view-transition-name: box">');
    const log = [];
    follow(log, 'same names', document.startViewTransition(() => { log.push('callback'); }));
    await wait(100);
    out.sameNames = log;
    style.remove();
  }
  {
    const log = [];
    const hear = (e) => { log.push(show(e.reason)); e.preventDefault(); };
    addEventListener('unhandledrejection', hear);
    document.startViewTransition(() => { log.push('skips'); }).skipTransition();
    await wait(50);
    document.startViewTransition(() => { log.push('throws'); throw new TypeError('no'); });
    await wait(100);
    const t = document.startViewTransition(() => { log.push('throws again'); throw new TypeError('no'); });
    t.ready.catch(() => {});
    await wait(100);
    const u = document.startViewTransition(() => { log.push('throws, asked'); throw new TypeError('no'); });
    u.updateCallbackDone; u.finished; u.ready;
    await wait(100);
    removeEventListener('unhandledrejection', hear);
    out.unhandled = log.sort();
  }
  {
    const log = [];
    const t = document.startViewTransition(() => {});
    out.same = [t.ready === t.ready, t.finished === t.finished, t.updateCallbackDone === t.updateCallbackDone];
    let open;
    out.waits = String(t.waitUntil(new Promise((done) => { open = done; })));
    follow(log, 't', t);
    await t.ready;
    await wait(400);
    log.push('open');
    open();
    await wait(100);
    out.waited = log;
  }
  const attempt = (f) => { try { return String(f()); } catch (e) { return show(e); } };
  out.errors = [attempt(() => document.startViewTransition(1)), attempt(() => document.startViewTransition({ types: 5 })), attempt(() => new ViewTransition()), attempt(() => document.implementation.createHTMLDocument('').startViewTransition(() => {})), attempt(() => document.startViewTransition(null)), attempt(() => document.startViewTransition({ update: 5 })), attempt(() => { const wrong = Object.create(ViewTransition.prototype).ready; wrong.catch(() => {}); return wrong; }), attempt(() => ViewTransition.prototype.skipTransition.call({})), attempt(() => ViewTransitionTypeSet.prototype.add.call({}, 'a')), attempt(() => document.startViewTransition().waitUntil())];
  out.shape = [Object.prototype.toString.call(document.startViewTransition(() => {})), document.startViewTransition.length, Object.getOwnPropertyNames(ViewTransition.prototype), Object.getOwnPropertyNames(ViewTransitionTypeSet.prototype)];
  return out;
})()
